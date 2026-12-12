import SwiftUI
import UIKit
import QuartzCore

/// Owns one play session: the runtime, input routing, HUD sampling and per-game settings.
final class PlayerModel: ObservableObject {
    let game: GameEntry
    let perf = PerfMonitor()

    @Published var settings: GameSettings {
        didSet {
            onSettingsChanged?(settings)
            settingsDidChange(from: oldValue)
        }
    }
    @Published var layout: TouchLayout { didSet { scheduleLayoutSave() } }
    @Published var editing = false {
        didSet { if !editing { flushLayoutSave() } }
    }
    /// Multiplier chosen by adaptive resolution (1 = full user-selected resolution).
    @Published var dynamicScale: Double = 1
    @Published var paused = false
    @Published var gamepadConnected = false
    @Published var selectedID: String?
    @Published var selectedScale: Double = 1
    @Published var errorMessage: String?

    var onSettingsChanged: ((GameSettings) -> Void)?
    /// Called with a fresh bookmark when iOS reports the saved one as stale.
    var onBookmarkRefreshed: ((Data) -> Void)?

    private var runtime: GameRuntime?
    private let gamepad = GamepadManager()
    private var accessedURL: URL?
    private var hasSecurityScopedAccess = false
    private var observers: [NSObjectProtocol] = []
    private var layoutSaveWork: DispatchWorkItem?

    init(game: GameEntry) {
        self.game = game
        self.settings = game.settings
        self.layout = (LayoutStore.load(game.id) ?? .standard).sanitized()
    }

    func boot(layer: CAMetalLayer) {
        guard runtime == nil else { return }
        guard let descriptor = RuntimeRegistry.descriptor(for: game.runtimeID) else {
            errorMessage = RuntimeRegistry.preflight(for: game) ?? "Runtime unavailable."
            Diagnostics.shared.record("runtime", "Unknown runtime \(game.runtimeID) for game \(game.id.uuidString).")
            return
        }
        if let problem = RuntimeRegistry.preflight(for: game) {
            errorMessage = problem
            Diagnostics.shared.record("runtime", "Preflight blocked \(descriptor.id) for game \(game.id.uuidString): \(problem)")
            return
        }
        guard let makeRuntime = descriptor.make else { return }
        let rt = makeRuntime(game)
        runtime = rt
        rt.attach(layer: layer)

        let resolved = game.resolveBookmark()
        accessedURL = resolved?.url
        if game.bookmark != nil && accessedURL == nil {
            errorMessage = "PortDeck could not resolve this game's saved file or folder permission. Remove and re-add the game folder in Files, then try again."
            Diagnostics.shared.record("files", "Could not resolve saved bookmark for game \(game.id.uuidString).")
            rt.stop()
            runtime = nil
            return
        }
        if let url = accessedURL {
            hasSecurityScopedAccess = url.startAccessingSecurityScopedResource()
            if !hasSecurityScopedAccess {
                Diagnostics.shared.record("files", "Could not start security-scoped access for game \(game.id.uuidString).")
            } else if resolved?.isStale == true, let url = accessedURL,
                      let fresh = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
                onBookmarkRefreshed?(fresh)
                Diagnostics.shared.record("files", "Refreshed stale bookmark for game \(game.id.uuidString).")
            }
        }

        do {
            try rt.start(gameURL: accessedURL, settings: settings)
        } catch {
            errorMessage = error.localizedDescription
            Diagnostics.shared.record("runtime", "Runtime start failed for game \(game.id.uuidString): \(error.localizedDescription)")
            rt.stop()
            runtime = nil
            releaseGameAccess()
            return
        }

        Diagnostics.shared.record("runtime", "Started runtime \(descriptor.id) for game \(game.id.uuidString).")
        perf.framesProvider = { [weak rt] in rt?.framesPresented ?? 0 }
        perf.onScaleSuggestion = { [weak self] value in
            self?.dynamicScale = value
            Diagnostics.shared.record("perf", String(format: "Adaptive resolution multiplier is now %.2f.", value))
        }
        configurePerf()
        perf.start()
        rt.setTargetFPS(settings.frameRateCap.rawValue)
        forwardThermalState()
        observeSystemPressure()

        gamepad.onEvent = { [weak self] in self?.send($0) }
        gamepad.onConnectionChange = { [weak self] connected in self?.gamepadConnected = connected }
        gamepad.start()

        UIApplication.shared.isIdleTimerDisabled = true
    }

    func shutdown() {
        flushLayoutSave()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        runtime?.stop()
        runtime = nil
        perf.stop()
        gamepad.stop()
        releaseGameAccess()
        UIApplication.shared.isIdleTimerDisabled = false
        Diagnostics.shared.record("runtime", "Stopped play session for game \(game.id.uuidString).")
    }

    private func releaseGameAccess() {
        if hasSecurityScopedAccess { accessedURL?.stopAccessingSecurityScopedResource() }
        hasSecurityScopedAccess = false
        accessedURL = nil
    }

    // MARK: Performance plumbing

    private func configurePerf() {
        perf.collectsDetails = settings.showHUD
        perf.targetFPS = Double(settings.frameRateCap.rawValue)
        perf.userScale = settings.resolutionScale
        perf.adaptsResolution = settings.dynamicResolution
    }

    private func settingsDidChange(from old: GameSettings) {
        configurePerf()
        if old.frameRateCap != settings.frameRateCap {
            runtime?.setTargetFPS(settings.frameRateCap.rawValue)
        }
        if !settings.dynamicResolution && dynamicScale != 1 { dynamicScale = 1 }
    }

    private func forwardThermalState() {
        runtime?.setThermalState(Int(ProcessInfo.processInfo.thermalState.rawValue))
    }

    /// Forwards memory warnings and thermal changes to the core. Heavy cores (for example
    /// Windows compatibility layers) can shed caches or lower internal quality before iOS
    /// terminates the app.
    private func observeSystemPressure() {
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification,
                                        object: nil, queue: .main) { [weak self] _ in
            let used = PerfMonitor.footprintMB()
            Diagnostics.shared.record("runtime", String(format: "Memory warning at %.0f MB footprint.", used))
            self?.runtime?.handleMemoryWarning()
        })
        observers.append(nc.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification,
                                        object: nil, queue: .main) { [weak self] _ in
            self?.forwardThermalState()
        })
    }

    // MARK: Layout persistence

    /// Dragging a control changes the layout on every touch event; writing JSON to UserDefaults
    /// each time is wasteful, so saves are coalesced and flushed when editing ends.
    private func scheduleLayoutSave() {
        layoutSaveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let strongSelf = self else { return }
            LayoutStore.save(strongSelf.layout, for: strongSelf.game.id)
        }
        layoutSaveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: work)
    }

    private func flushLayoutSave() {
        guard layoutSaveWork != nil else { return }
        layoutSaveWork?.cancel()
        layoutSaveWork = nil
        LayoutStore.save(layout, for: game.id)
    }

    func send(_ event: InputEvent) { runtime?.send(event) }
    func resize(_ size: CGSize) { runtime?.resize(drawableSize: size) }

    func setPaused(_ value: Bool) {
        paused = value
        runtime?.setPaused(value)
    }

    func select(_ id: String?) {
        guard selectedID != id else { return }
        selectedID = id
        if let id, let el = layout.elements.first(where: { $0.id == id }) {
            selectedScale = Double(el.scale)
        }
    }

    func setScale(_ value: Double) {
        selectedScale = value
        guard let id = selectedID, let i = layout.elements.firstIndex(where: { $0.id == id }) else { return }
        layout.elements[i].scale = CGFloat(value)
    }

    func resetLayout() {
        layout = .standard
        select(nil)
    }
}
