import Foundation
import QuartzCore
import Darwin

/// Decides how far to lower render resolution. Pure logic (no UIKit) so it can be unit-tested.
///
/// - Thermal pressure and Low Power Mode always lower the ceiling.
/// - Frame-rate driven adaptation only runs when the caller knows the target frame rate.
///   With an unknown target a game that is simply locked to 30 fps would be pushed to the
///   resolution floor for no benefit.
/// - Raising resolution requires several good seconds in a row, and that wait doubles if the
///   last raise was quickly undone, so the scale settles instead of oscillating (every change
///   reallocates the drawables and can make a core rebuild its swapchain).
struct AdaptiveResolution {
    static let floorScale = 0.6
    static let step = 0.1

    private(set) var scale: Double = 1.0
    private var slowSamples = 0
    private var fastSamples = 0
    private var raiseAfter = 8
    private var samplesSinceRaise = 10_000

    mutating func reset() { self = AdaptiveResolution() }

    static func ceiling(thermal: ProcessInfo.ThermalState, lowPower: Bool) -> Double {
        var value = 1.0
        switch thermal {
        case .serious: value = 0.75
        case .critical: value = floorScale
        default: break
        }
        if lowPower { value = min(value, 0.8) }
        return value
    }

    /// Feed one sample per second. Returns the new scale multiplier in `floorScale...1`.
    @discardableResult
    mutating func update(fps: Double, targetFPS: Double,
                         thermal: ProcessInfo.ThermalState, lowPower: Bool) -> Double {
        let ceiling = Self.ceiling(thermal: thermal, lowPower: lowPower)
        samplesSinceRaise = min(samplesSinceRaise + 1, 10_000)

        if scale > ceiling {
            scale = ceiling
            slowSamples = 0
            fastSamples = 0
        }

        guard targetFPS > 0, fps > 0 else {
            slowSamples = 0
            fastSamples = 0
            if scale < ceiling { scale = Self.snap(min(ceiling, scale + Self.step)) }
            return scale
        }

        if fps < targetFPS * 0.9 {
            fastSamples = 0
            slowSamples += 1
            if slowSamples >= 2 {
                slowSamples = 0
                let lowered = Self.snap(max(Self.floorScale, scale - Self.step))
                if lowered < scale {
                    raiseAfter = samplesSinceRaise <= 15 ? min(raiseAfter * 2, 64) : 8
                    scale = lowered
                }
            }
        } else if fps >= targetFPS * 0.97 {
            slowSamples = 0
            fastSamples += 1
            if fastSamples >= raiseAfter, scale < ceiling {
                fastSamples = 0
                scale = Self.snap(min(ceiling, scale + Self.step))
                samplesSinceRaise = 0
            }
        } else {
            slowSamples = 0
        }
        return scale
    }

    private static func snap(_ value: Double) -> Double { (value * 100).rounded() / 100 }
}

/// FPS, frame time, thermal state, render scale and (when the HUD is visible) CPU and memory,
/// sampled once a second. All readings are published as one value so SwiftUI redraws once.
final class PerfMonitor: ObservableObject {
    struct Stats: Equatable {
        var fps: Double = 0
        var frameMS: Double = 0
        var cpuPercent: Double = 0
        var ramMB: Double = 0
        var thermal: String = "Nominal"
        var renderScale: Double = 1
    }

    @Published private(set) var stats = Stats()

    var fps: Double { stats.fps }
    var frameMS: Double { stats.frameMS }
    var cpuPercent: Double { stats.cpuPercent }
    var ramMB: Double { stats.ramMB }
    var thermal: String { stats.thermal }
    var renderScale: Double { stats.renderScale }

    var framesProvider: (() -> UInt64)?
    /// Walking every thread for CPU use is the costliest part of sampling, so it only runs
    /// while the HUD is visible.
    var collectsDetails = true
    /// Explicit frame-rate target in fps; 0 means unknown.
    var targetFPS: Double = 0
    /// The user's own resolution scale; the HUD shows this multiplied by the adaptive factor.
    var userScale: Double = 1
    var adaptsResolution = false {
        didSet { if !adaptsResolution { resolution.reset() } }
    }
    /// Called on the main thread when the adaptive multiplier changes.
    var onScaleSuggestion: ((Double) -> Void)?

    private var resolution = AdaptiveResolution()
    private var timer: Timer?
    private var lastFrames: UInt64 = 0
    private var lastTime: CFTimeInterval = CACurrentMediaTime()

    func start() {
        stop()
        resolution.reset()
        lastFrames = framesProvider?() ?? 0
        lastTime = CACurrentMediaTime()
        let t = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in self?.sample() }
        t.tolerance = 0.1
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func sample() {
        let now = CACurrentMediaTime()
        let frames = framesProvider?() ?? 0
        let dt = max(0.001, now - lastTime)
        let delta = frames >= lastFrames ? frames - lastFrames : 0
        let fps = Double(delta) / dt
        lastFrames = frames
        lastTime = now

        let thermalState = ProcessInfo.processInfo.thermalState
        var next = stats
        next.fps = fps
        next.frameMS = fps > 0 ? 1000.0 / fps : 0
        next.thermal = PerfMonitor.name(for: thermalState)
        if collectsDetails {
            next.cpuPercent = PerfMonitor.cpuUsage()
            next.ramMB = PerfMonitor.footprintMB()
        }

        var adaptive = 1.0
        if adaptsResolution {
            let before = resolution.scale
            adaptive = resolution.update(fps: fps, targetFPS: targetFPS, thermal: thermalState,
                                         lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
            if adaptive != before { onScaleSuggestion?(adaptive) }
        }
        next.renderScale = userScale * adaptive
        if next != stats { stats = next }
    }

    static func name(for state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: return "Nominal"
        case .fair: return "Fair"
        case .serious: return "Serious"
        case .critical: return "Critical"
        @unknown default: return "Unknown"
        }
    }

    static func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return kr == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576.0 : 0
    }

    /// Sum over all threads, so values above 100 mean more than one core is busy.
    static func cpuUsage() -> Double {
        var threads: thread_act_array_t?
        var count = mach_msg_type_number_t(0)
        guard task_threads(mach_task_self_, &threads, &count) == KERN_SUCCESS, let threads else { return 0 }
        var total = 0.0
        for i in 0..<Int(count) {
            var info = thread_basic_info()
            var infoCount = mach_msg_type_number_t(THREAD_INFO_MAX)
            let kr = withUnsafeMutablePointer(to: &info) { ptr in
                ptr.withMemoryRebound(to: integer_t.self, capacity: Int(infoCount)) {
                    thread_info(threads[i], thread_flavor_t(THREAD_BASIC_INFO), $0, &infoCount)
                }
            }
            if kr == KERN_SUCCESS, info.flags & TH_FLAGS_IDLE == 0 {
                total += Double(info.cpu_usage) / Double(TH_USAGE_SCALE) * 100.0
            }
        }
        vm_deallocate(mach_task_self_,
                      vm_address_t(UInt(bitPattern: threads)),
                      vm_size_t(Int(count) * MemoryLayout<thread_t>.stride))
        return total
    }
}
