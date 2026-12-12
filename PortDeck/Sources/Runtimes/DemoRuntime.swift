import UIKit
import Metal
import QuartzCore

/// Minimal Metal runtime used to verify the shell: it clears the drawable to a colour that
/// shifts over time and reacts to the move stick and held buttons.
final class DemoRuntime: NSObject, GameRuntime {
    private(set) var framesPresented: UInt64 = 0
    private weak var layer: CAMetalLayer?
    private var queue: MTLCommandQueue?
    private var link: CADisplayLink?
    private var paused = false
    private var phase: Double = 0
    private var stick = SIMD2<Float>(0, 0)
    private var heldButtons = Set<GameButton>()
    private var lookAccum: Float = 0

    func attach(layer: CAMetalLayer) {
        guard let device = MTLCreateSystemDefaultDevice() else { return }
        layer.device = device
        layer.pixelFormat = .bgra8Unorm
        layer.framebufferOnly = true
        self.layer = layer
        queue = device.makeCommandQueue()
    }

    func start(gameURL: URL?, settings: GameSettings) throws {
        guard layer?.device != nil, queue != nil else {
            throw RuntimeError.message("Metal is not available on this device.")
        }
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.preferredFrameRateRange = Self.frameRateRange(for: targetFPS)
        l.add(to: .main, forMode: .common)
        link = l
    }

    private var targetFPS = 0

    private static func frameRateRange(for fps: Int) -> CAFrameRateRange {
        if fps > 0 {
            let value = Float(fps)
            return CAFrameRateRange(minimum: value, maximum: value, preferred: value)
        }
        return CAFrameRateRange(minimum: 30, maximum: 120, preferred: 60)
    }

    func setTargetFPS(_ fps: Int) {
        targetFPS = fps
        link?.preferredFrameRateRange = Self.frameRateRange(for: fps)
    }

    func resize(drawableSize: CGSize) {}

    func setPaused(_ paused: Bool) {
        self.paused = paused
        // A paused display link stops waking the CPU 60-120 times a second.
        link?.isPaused = paused
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    func send(_ event: InputEvent) {
        switch event {
        case .axis(.leftStick, let x, let y): stick = SIMD2<Float>(x, y)
        case .button(let button, let down):
            if down { heldButtons.insert(button) } else { heldButtons.remove(button) }
        case .look(let dx, _): lookAccum += dx
        default: break
        }
    }

    @objc private func tick(_ link: CADisplayLink) {
        guard !paused, let layer, let queue, let drawable = layer.nextDrawable() else { return }
        // Advance by real frame time so the animation speed does not depend on the refresh rate.
        phase += max(0.001, min(0.1, link.targetTimestamp - link.timestamp))
        func clamp(_ v: Double) -> Double { min(1, max(0, v)) }
        let r = clamp(0.18 + 0.10 * sin(phase) + Double(stick.x) * 0.35)
        let g = clamp(0.20 + 0.10 * sin(phase * 0.7) + Double(stick.y) * 0.35)
        let lookTint: Double = Double(lookAccum.truncatingRemainder(dividingBy: 200)) / 600.0
        let heldTint: Double = heldButtons.isEmpty ? 0.0 : 0.3
        let b = clamp(0.30 + 0.10 * cos(phase * 0.5) + lookTint + heldTint)
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawable.texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: r, green: g, blue: b, alpha: 1)
        guard let cb = queue.makeCommandBuffer(),
              let enc = cb.makeRenderCommandEncoder(descriptor: pass) else { return }
        enc.endEncoding()
        cb.present(drawable)
        cb.commit()
        framesPresented += 1
    }
}
