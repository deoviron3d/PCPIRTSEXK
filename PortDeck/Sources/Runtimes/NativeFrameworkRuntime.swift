import UIKit
import Darwin

/// Drives a game core that ships as an embedded framework and exports the C functions in
/// Runtime/portdeck_runtime.h. Because the shell only resolves symbols at run time, adding
/// or swapping a core never requires relinking the launcher.
final class NativeFrameworkRuntime: GameRuntime {
    private typealias Ctx = UnsafeMutableRawPointer?
    private typealias CreateFn = @convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutableRawPointer?
    private typealias StartFn = @convention(c) (Ctx, UnsafePointer<CChar>?, Int32, Int32) -> Int32
    private typealias ResizeFn = @convention(c) (Ctx, Int32, Int32) -> Void
    private typealias PauseFn = @convention(c) (Ctx, Int32) -> Void
    private typealias StopFn = @convention(c) (Ctx) -> Void
    private typealias ButtonFn = @convention(c) (Ctx, Int32, Int32) -> Void
    private typealias AxisFn = @convention(c) (Ctx, Int32, Float, Float) -> Void
    private typealias LookFn = @convention(c) (Ctx, Float, Float) -> Void
    private typealias PointerFn = @convention(c) (Ctx, Float, Float, Int32) -> Void
    private typealias FramesFn = @convention(c) (Ctx) -> UInt64
    private typealias TargetFPSFn = @convention(c) (Ctx, Int32) -> Void
    private typealias MemoryWarningFn = @convention(c) (Ctx) -> Void
    private typealias ThermalFn = @convention(c) (Ctx, Int32) -> Void
    private typealias ABIVersionFn = @convention(c) () -> UInt32
    private static let supportedABIVersion: UInt32 = 1

    private let frameworkName: String
    private var handle: UnsafeMutableRawPointer?
    private var ctx: UnsafeMutableRawPointer?
    private weak var layer: CAMetalLayer?

    private var fnStart: StartFn?
    private var fnResize: ResizeFn?
    private var fnPause: PauseFn?
    private var fnStop: StopFn?
    private var fnButton: ButtonFn?
    private var fnAxis: AxisFn?
    private var fnLook: LookFn?
    private var fnPointer: PointerFn?
    private var fnFrames: FramesFn?
    private var fnTargetFPS: TargetFPSFn?
    private var fnMemoryWarning: MemoryWarningFn?
    private var fnThermal: ThermalFn?

    init(frameworkName: String) {
        self.frameworkName = frameworkName
    }

    var framesPresented: UInt64 {
        guard let fnFrames, ctx != nil else { return 0 }
        return fnFrames(ctx)
    }

    func attach(layer: CAMetalLayer) {
        self.layer = layer
    }

    /// Checks that a framework is embedded in this signed app. iOS does not permit this app to
    /// download arbitrary executable cores and load them; add signed frameworks at build time.
    static func isValidFrameworkName(_ frameworkName: String) -> Bool {
        frameworkName.range(of: "^[A-Za-z0-9_-]+$", options: .regularExpression) != nil
    }

    static func preflight(frameworkName: String) -> String? {
        guard isValidFrameworkName(frameworkName) else {
            return "Enter a valid embedded framework name (letters, numbers, underscores, or hyphens)."
        }
        guard let base = Bundle.main.privateFrameworksPath else {
            return "This PortDeck build has no embedded Frameworks directory. Add the signed core framework to the Xcode Embed Frameworks phase."
        }
        let root = URL(fileURLWithPath: base, isDirectory: true).standardizedFileURL
        let framework = root.appendingPathComponent("\(frameworkName).framework", isDirectory: true).standardizedFileURL
        guard framework.path.hasPrefix(root.path + "/"),
              FileManager.default.fileExists(atPath: framework.path) else {
            return "\(frameworkName).framework is not embedded in this PortDeck build. Add and sign it in Xcode, then rebuild the app."
        }
        guard let bundle = Bundle(url: framework),
              let executableURL = bundle.executableURL,
              executableURL.standardizedFileURL.path.hasPrefix(framework.path + "/"),
              FileManager.default.isExecutableFile(atPath: executableURL.path) else {
            return "\(frameworkName).framework is present but its executable is missing or invalid. Rebuild and embed the framework."
        }
        return nil
    }

    func start(gameURL: URL?, settings: GameSettings) throws {
        guard ctx == nil else {
            throw RuntimeError.message("\(frameworkName) is already running. Stop the current game before starting another.")
        }
        if let problem = Self.preflight(frameworkName: frameworkName) {
            throw RuntimeError.message(problem)
        }
        guard let base = Bundle.main.privateFrameworksPath else {
            throw RuntimeError.message("This app has no embedded frameworks.")
        }
        let baseURL = URL(fileURLWithPath: base, isDirectory: true).standardizedFileURL
        let frameworkURL = baseURL.appendingPathComponent("\(frameworkName).framework", isDirectory: true).standardizedFileURL
        guard let frameworkBundle = Bundle(url: frameworkURL),
              let executableURL = frameworkBundle.executableURL,
              executableURL.standardizedFileURL.path.hasPrefix(frameworkURL.path + "/") else {
            throw RuntimeError.message("The embedded core framework has an invalid executable path.")
        }
        let path = executableURL.path
        if handle == nil {
            guard let loaded = dlopen(path, RTLD_NOW | RTLD_LOCAL) else {
                let reason = dlerror().map { String(cString: $0) } ?? "unknown error"
                throw RuntimeError.message("Could not load \(frameworkName): \(reason)")
            }
            handle = loaded
        }

        if let abiVersion: ABIVersionFn = symbol("pd_abi_version") {
            let actual = abiVersion()
            guard actual == Self.supportedABIVersion else {
                unloadIfContextWasNotCreated()
                throw RuntimeError.message("\(frameworkName) uses PortDeck runtime ABI version \(actual); this app supports version \(Self.supportedABIVersion).")
            }
        }

        guard let create: CreateFn = symbol("pd_create"), let start: StartFn = symbol("pd_start") else {
            // No runtime context exists yet, so it is safe to unload a framework
            // that failed ABI validation. This also makes a retry leak-free.
            unloadIfContextWasNotCreated()
            throw RuntimeError.message("\(frameworkName) does not export pd_create / pd_start.")
        }
        fnStart = start
        fnResize = symbol("pd_resize")
        fnPause = symbol("pd_pause")
        fnStop = symbol("pd_stop")
        fnButton = symbol("pd_button")
        fnAxis = symbol("pd_axis")
        fnLook = symbol("pd_look")
        fnPointer = symbol("pd_pointer")
        fnFrames = symbol("pd_frames")
        fnTargetFPS = symbol("pd_set_target_fps")
        fnMemoryWarning = symbol("pd_memory_warning")
        fnThermal = symbol("pd_thermal_state")

        guard let layer else {
            unloadIfContextWasNotCreated()
            throw RuntimeError.message("No render surface is attached.")
        }
        ctx = create(Unmanaged.passUnretained(layer).toOpaque())
        guard ctx != nil else {
            unloadIfContextWasNotCreated()
            throw RuntimeError.message("\(frameworkName) failed to create a context.")
        }

        let size = layer.drawableSize
        let rc: Int32 = (gameURL?.path ?? "").withCString {
            start(ctx, $0, Int32(size.width), Int32(size.height))
        }
        if rc != 0 {
            // The core may have allocated internal resources during pd_start.
            // Run its stop hook before reporting the failure.
            stop()
            throw RuntimeError.message("\(frameworkName) failed to start (code \(rc)).")
        }
    }

    func resize(drawableSize: CGSize) {
        guard ctx != nil else { return }
        fnResize?(ctx, Int32(drawableSize.width), Int32(drawableSize.height))
    }

    func setPaused(_ paused: Bool) {
        guard ctx != nil else { return }
        fnPause?(ctx, paused ? 1 : 0)
    }

    func stop() {
        guard ctx != nil else { return }
        fnStop?(ctx)
        ctx = nil
        // Keep successfully initialized framework code loaded: it may own process-wide
        // state or worker threads even after its per-game context has stopped.
    }

    private func unloadIfContextWasNotCreated() {
        guard ctx == nil, let handle else { return }
        dlclose(handle)
        self.handle = nil
        fnStart = nil
        fnResize = nil
        fnPause = nil
        fnStop = nil
        fnButton = nil
        fnAxis = nil
        fnLook = nil
        fnPointer = nil
        fnFrames = nil
        fnTargetFPS = nil
        fnMemoryWarning = nil
        fnThermal = nil
    }

    func setTargetFPS(_ fps: Int) {
        guard ctx != nil else { return }
        fnTargetFPS?(ctx, Int32(fps))
    }

    func handleMemoryWarning() {
        guard ctx != nil else { return }
        fnMemoryWarning?(ctx)
    }

    func setThermalState(_ level: Int) {
        guard ctx != nil else { return }
        fnThermal?(ctx, Int32(level))
    }

    func send(_ event: InputEvent) {
        guard ctx != nil else { return }
        switch event {
        case .button(let b, let down): fnButton?(ctx, Int32(b.rawValue), down ? 1 : 0)
        case .axis(let a, let x, let y): fnAxis?(ctx, Int32(a.rawValue), x, y)
        case .look(let dx, let dy): fnLook?(ctx, dx, dy)
        case .pointer(let p, let down): fnPointer?(ctx, Float(p.x), Float(p.y), down ? 1 : 0)
        }
    }

    private func symbol<T>(_ name: String) -> T? {
        guard let handle, let p = dlsym(handle, name) else { return nil }
        return unsafeBitCast(p, to: T.self)
    }
}
