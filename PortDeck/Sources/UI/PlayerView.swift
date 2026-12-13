import SwiftUI

struct HUDView: View {
    @ObservedObject var perf: PerfMonitor

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            Text(perf.fps > 0
                 ? String(format: "%.0f FPS  %.1f ms", perf.fps, perf.frameMS)
                 : "FPS —  ·  frame time —")
            Text(perf.cpuPercent > 0 || perf.ramMB > 0
                 ? String(format: "CPU %@  RAM %@", perf.cpuPercent > 0 ? String(format: "%.0f%%", perf.cpuPercent) : "—",
                          perf.ramMB > 0 ? ByteCountFormatter.string(fromByteCount: Int64(perf.ramMB * 1_048_576), countStyle: .memory) : "—")
                 : "CPU / memory unavailable")
            Text(String(format: "Scale %.2fx  ·  Thermal %@", perf.renderScale, perf.thermal))
        }
        .font(.system(size: 11, weight: .medium, design: .monospaced))
        .foregroundColor(.white)
        .padding(6)
        .background(Color.black.opacity(0.45))
        .cornerRadius(6)
        .allowsHitTesting(false)
    }
}

struct PlayerView: View {
    @StateObject private var model: PlayerModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var showMenu = false
    private let onSettingsChanged: (GameSettings) -> Void
    private let onBookmarkRefreshed: (Data) -> Void

    init(game: GameEntry,
         onBookmarkRefreshed: @escaping (Data) -> Void = { _ in },
         onSettingsChanged: @escaping (GameSettings) -> Void) {
        _model = StateObject(wrappedValue: PlayerModel(game: game))
        self.onBookmarkRefreshed = onBookmarkRefreshed
        self.onSettingsChanged = onSettingsChanged
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            PlayerSurface(model: model).ignoresSafeArea()

            VStack {
                HStack(alignment: .top) {
                    Button { showMenu = true } label: {
                        Image(systemName: "line.3.horizontal")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 40, height: 40)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Circle())
                    }
                    Spacer()
                    if model.settings.showHUD { HUDView(perf: model.perf) }
                }
                Spacer()
                if model.editing { editBar }
            }
            .padding(12)
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            model.onSettingsChanged = onSettingsChanged
            model.onBookmarkRefreshed = onBookmarkRefreshed
        }
        .onDisappear { model.shutdown() }
        .onChange(of: showMenu) { open in model.setPaused(open || scenePhase != .active) }
        .onChange(of: scenePhase) { phase in model.setPaused(phase != .active || showMenu) }
        .sheet(isPresented: $showMenu) {
            PlayerMenu(model: model) {
                showMenu = false
                dismiss()
            }
        }
        .alert("Couldn't start", isPresented: Binding(
            get: { model.errorMessage != nil },
            set: { if !$0 { model.errorMessage = nil } }
        )) {
            Button("Close") { dismiss() }
        } message: {
            Text(model.errorMessage ?? "")
        }
    }

    private var editBar: some View {
        HStack(spacing: 14) {
            Text(model.selectedID == nil ? "Tap a control to select it" : "Size")
                .font(.footnote)
                .foregroundColor(.white)
            Slider(
                value: Binding(get: { model.selectedScale }, set: { model.setScale($0) }),
                in: 0.5...2.0
            )
            .frame(maxWidth: 220)
            .disabled(model.selectedID == nil)
            Button("Reset") { model.resetLayout() }
            Button("Done") { model.editing = false }
                .fontWeight(.semibold)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.65))
        .cornerRadius(12)
    }
}

struct PlayerMenu: View {
    @ObservedObject var model: PlayerModel
    let onQuit: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Resume") { dismiss() }
                    Button("Edit touch layout") {
                        model.editing = true
                        dismiss()
                    }
                    Button("Reset touch layout") { model.resetLayout() }
                }

                Section("Display") {
                    Picker("Mode", selection: $model.settings.displayMode) {
                        ForEach(DisplayMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Picker("Aspect", selection: $model.settings.aspect) {
                        ForEach(AspectOption.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    VStack(alignment: .leading) {
                        Text(String(format: "Resolution scale %.2fx", model.settings.resolutionScale))
                        Slider(value: $model.settings.resolutionScale, in: 0.4...1.0, step: 0.05)
                    }
                    Picker("Frame rate", selection: $model.settings.frameRateCap) {
                        ForEach(FrameRateCap.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("Adaptive resolution", isOn: $model.settings.dynamicResolution)
                    Toggle("Performance HUD", isOn: $model.settings.showHUD)
                }

                Section("Controls") {
                    VStack(alignment: .leading) {
                        Text(String(format: "Touch opacity %.0f%%", model.settings.touchOpacity * 100))
                        Slider(value: $model.settings.touchOpacity, in: 0.2...1.0)
                    }
                    VStack(alignment: .leading) {
                        Text(String(format: "Look sensitivity %.2fx", model.settings.lookSensitivity))
                        Slider(value: $model.settings.lookSensitivity, in: 0.3...3.0)
                    }
                    Picker("ADS", selection: $model.settings.adsMode) {
                        ForEach(AdsMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Toggle("Hide touch controls with a controller", isOn: $model.settings.hideTouchWithGamepad)
                }

                Section {
                    Button("Quit game", role: .destructive, action: onQuit)
                }
            }
            .navigationTitle(model.game.title)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
