import UIKit
import QuartzCore

enum GameButton: Int, Codable, CaseIterable {
    case a, b, x, y, lb, rb, lt, rt, l3, r3, start, select
    case dpadUp, dpadDown, dpadLeft, dpadRight
}

enum GameAxis: Int {
    case leftStick = 0
    case rightStick = 1
}

enum InputEvent {
    case button(GameButton, Bool)
    case axis(GameAxis, Float, Float)      // x right, y up, each -1...1
    case look(Float, Float)                // relative pointer/camera delta in points
    case pointer(CGPoint, Bool)            // normalised 0...1 position, down state
}

enum RuntimeError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        if case .message(let m) = self { return m }
        return nil
    }
}

/// Everything the shell needs from a game core. Each core implements this once;
/// the library, input, HUD and display code are shared.
protocol GameRuntime: AnyObject {
    /// Frames the core has presented so far (drives the FPS counter).
    var framesPresented: UInt64 { get }
    func attach(layer: CAMetalLayer)
    func start(gameURL: URL?, settings: GameSettings) throws
    func resize(drawableSize: CGSize)
    func setPaused(_ paused: Bool)
    func stop()
    func send(_ event: InputEvent)
    /// Optional hints. Cores that do not care can ignore them (default implementations are no-ops).
    /// `fps` is 0 for "automatic".
    func setTargetFPS(_ fps: Int)
    func handleMemoryWarning()
    /// 0 nominal, 1 fair, 2 serious, 3 critical (ProcessInfo.ThermalState order).
    func setThermalState(_ level: Int)
}

extension GameRuntime {
    func setTargetFPS(_ fps: Int) {}
    func handleMemoryWarning() {}
    func setThermalState(_ level: Int) {}
}

/// Describes a core that lives in another app. PortDeck cannot render it, so it hands the player
/// over instead and keeps the library entry, folder access and instructions.
struct HandoffConfig {
    let appName: String
    let steps: [String]
    let note: String?
    let allowsCustomName: Bool
}

struct RuntimeDescriptor: Identifiable {
    let id: String
    let title: String
    let summary: String
    var needsLibrary: Bool = false
    /// nil for hand-off cores, which are not rendered inside PortDeck.
    var make: ((GameEntry) -> GameRuntime)? = nil
    var handoff: HandoffConfig? = nil
}

enum RuntimeRegistry {
    static let all: [RuntimeDescriptor] = [
        RuntimeDescriptor(
            id: "demo",
            title: "Test pattern",
            summary: "Draws an animated Metal frame that reacts to input. Use it to check controls, HUD and display modes.",
            make: { _ in DemoRuntime() }
        ),
        RuntimeDescriptor(
            id: "native",
            title: "Native core",
            summary: "Loads an embedded <Name>.framework and drives it through the PortDeck runtime ABI.",
            needsLibrary: true,
            make: { NativeFrameworkRuntime(frameworkName: $0.libraryName ?? "") }
        )
    ] + HandoffProfiles.all

    static func descriptor(for id: String) -> RuntimeDescriptor? {
        all.first { $0.id == id }
    }

    /// Validates the selected execution path before creating a renderer. A hand-off runtime is
    /// intentionally not considered an in-process runtime, and a native core must be embedded
    /// in the signed application bundle before iOS can load it.
    static func preflight(for game: GameEntry) -> String? {
        guard let descriptor = descriptor(for: game.runtimeID) else {
            return "The selected runtime (\(game.runtimeID)) is not registered in this PortDeck build. Choose a supported runtime or update the app."
        }
        guard descriptor.make != nil else {
            return "\(descriptor.title) runs as a separate app and cannot be rendered inside PortDeck. Open its hand-off instructions instead."
        }
        if game.runtimeID == "native" {
            return NativeFrameworkRuntime.preflight(frameworkName: game.libraryName ?? "")
        }
        return nil
    }
}
