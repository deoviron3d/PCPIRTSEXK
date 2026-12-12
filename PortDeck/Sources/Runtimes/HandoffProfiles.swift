import SwiftUI
import UIKit

/// Apps that run games on their own and cannot be embedded in PortDeck. Each profile keeps the
/// game in the PortDeck library and walks the player through opening it in that app.
enum HandoffProfiles {
    static let iridium = RuntimeDescriptor(
        id: "iridium",
        title: "Iridium (hand-off)",
        summary: "Windows games through the separately installed Iridium app.",
        handoff: HandoffConfig(
            appName: "Iridium",
            steps: [
                "Open Iridium and set up JIT under Launch Support.",
                "Tap Add Game and choose the game folder shown here.",
                "Choose the game's executable and add it to the library.",
                "Press Play inside Iridium."
            ],
            note: "Iridium 0.2.0 needs iOS 18+, JIT, and a signature that keeps the increased-memory-limit entitlement.",
            allowsCustomName: false
        )
    )

    static let playport = RuntimeDescriptor(
        id: "playport",
        title: "Playport (hand-off)",
        summary: "Windows games through the separately installed Playport app.",
        handoff: HandoffConfig(
            appName: "Playport",
            steps: [
                "Open Playport and install the game from your library onto the phone.",
                "Connect a controller.",
                "Press Play inside Playport."
            ],
            note: "From Playport's GitHub summary (stock, non-jailbroken iPhone, runs on the phone's own CPU and GPU). Check playport.dev for current setup.",
            allowsCustomName: false
        )
    )

    static let melonx = RuntimeDescriptor(
        id: "melonx",
        title: "MeloNX (Switch)",
        summary: "Nintendo Switch emulation through the separately installed MeloNX app (Ryujinx-based).",
        handoff: HandoffConfig(
            appName: "MeloNX",
            steps: [
                "Install MeloNX from its official release channel; PortDeck does not bundle or install it.",
                "Open MeloNX and import your own dumped prod.keys and system firmware using its file picker.",
                "Enable JIT with a supported method. MeloNX states that it cannot run games without JIT; on iOS 26 its guide specifies StikDebug.",
                "Import a game backup you are legally entitled to use (.XCI, .NSP, or supported homebrew) inside MeloNX.",
                "Connect a supported controller if desired, then launch the title from MeloNX."
            ],
            note: "MeloNX runs in its own process and cannot currently be embedded as a PortDeck GameRuntime. Its upstream guide requires JIT and Increased Memory Limit; Extended Virtual Addressing is device-dependent. Recommended hardware is iPhone 15 Pro or newer. PortDeck does not provide games, keys, firmware, or a JIT service.",
            allowsCustomName: false
        )
    )

    /// Builds one Switch title into a standalone, statically rewritten iOS app using nxnative.
    /// This is the no-JIT path; it is not the MeloNX emulator and is not hosted in PortDeck.
    static let nativeSwitch = RuntimeDescriptor(
        id: "switch-native",
        title: "Native Switch (no JIT)",
        summary: "Build a supported Switch title into its own iOS app with nxnative; game code runs natively on Apple silicon.",
        handoff: HandoffConfig(
            appName: "Native Switch title",
            steps: [
                "On an Apple-silicon Mac, install macOS 26.6+, Xcode 27.2, Homebrew, and Python 3.12+ (arm64).",
                "Run PortDeck's Tools/build_native_switch_ipa.sh with a folder of your own game dump and prod.keys, or a supported .nup / extracted Switch 2 dump.",
                "Wait for the per-game IPA build. The first build can take 30–60 minutes and needs substantial free disk space.",
                "Install the generated IPA on an iPhone running iOS 26+ with A17 Pro or newer, or an iPad with M1 or newer.",
                "Open the generated title app directly. Add its URL scheme here only if that build exposes one."
            ],
            note: "No JIT is used: nxnative rewrites the game's code for Apple silicon and supplies a Horizon-compatible host plus NVN-to-Metal graphics. This creates one standalone app per supported title; it does not turn PortDeck into a universal Switch emulator. Device and game compatibility are limited and must be checked upstream. PortDeck does not include games, keys, firmware, or title content.",
            allowsCustomName: false
        )
    )

    static let madeira = RuntimeDescriptor(
        id: "madeira",
        title: "Madeira (hand-off)",
        summary: "x86-64 Windows games through Madeira (Wine ARM64EC + FEX-Emu + DXMT, no jailbreak).",
        handoff: HandoffConfig(
            appName: "Madeira",
            steps: [
                "Get Madeira from its GitHub releases and sideload it. It is not on the App Store, and PortDeck cannot install it for you.",
                "Open Madeira and enable JIT with a supported method (for example StikDebug). JIT is needed every time you launch.",
                "Use \"Open game folder in Files\" here, then add that folder or the game's .exe inside Madeira.",
                "If the game complains about missing DLLs, supply the Microsoft Visual C++ runtime files; Madeira does not bundle them.",
                "Launch the game from Madeira and connect a controller if you want one."
            ],
            note: "Madeira is a research project: lighter titles are playable, heavy 3D games vary a lot and need plenty of RAM (newer Pro iPhones do best). It runs in its own process, so PortDeck keeps the library entry and folder access but the game's frame rate is whatever Madeira delivers. PortDeck's own performance settings do not apply to it.",
            allowsCustomName: false
        )
    )

    static let porthole = RuntimeDescriptor(
        id: "porthole",
        title: "Porthole (hand-off)",
        summary: "A launcher for Windows games on iPhone/iPad built on the Madeira runtime.",
        handoff: HandoffConfig(
            appName: "Porthole",
            steps: [
                "Install Porthole from its GitHub releases (sideload) and open it.",
                "Enable JIT the way Porthole's setup screen describes (it relies on StikDebug/StikJIT).",
                "Use \"Open game folder in Files\" here and add the game inside Porthole.",
                "Launch the game from Porthole."
            ],
            note: "Porthole uses the Madeira runtime, so the same limits apply: JIT is required, memory-hungry games may not run, and compatibility is per game. Check its release notes for current requirements.",
            allowsCustomName: false
        )
    )

    static let custom = RuntimeDescriptor(
        id: "handoff-custom",
        title: "Another app (hand-off)",
        summary: "Any app or per-game IPA you built yourself, for example from nxnative, bo2-ios or CyPort.",
        handoff: HandoffConfig(
            appName: "App",
            steps: [
                "Open the app.",
                "Import or select the game folder shown here if it asks for one.",
                "Start the game from inside that app."
            ],
            note: "Enter the app's name and, if it has one, its URL scheme when you add the game.",
            allowsCustomName: true
        )
    )

    static let all: [RuntimeDescriptor] = [nativeSwitch, melonx, iridium, playport, madeira, porthole, custom]
}

enum HandoffLauncher {
    static func schemeKey(_ runtimeID: String) -> String { "handoff.scheme." + runtimeID }

    static func clean(_ s: String) -> String {
        let candidate = s.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "://", with: "")
        guard candidate.range(of: "^[A-Za-z][A-Za-z0-9+.-]*$", options: .regularExpression) != nil else {
            return ""
        }
        return candidate
    }

    /// The per-game scheme wins; otherwise the shared default saved for that app.
    static func scheme(for game: GameEntry) -> String {
        if let s = game.handoffScheme, !clean(s).isEmpty { return clean(s) }
        return clean(UserDefaults.standard.string(forKey: schemeKey(game.runtimeID)) ?? "")
    }

    static func appURL(scheme: String) -> URL? {
        scheme.isEmpty ? nil : URL(string: scheme + "://")
    }

    /// Only the PortDeck identity crosses into the patched Madeira app.
    static func madeiraLaunchURL(for id: UUID) -> URL? {
        var components = URLComponents()
        components.scheme = "madeira"
        components.host = "portdeck"
        components.path = "/play"
        components.queryItems = [URLQueryItem(name: "id", value: id.uuidString)]
        return components.url
    }

    /// Files can open a folder through the shareddocuments scheme.
    static func filesURL(for folder: URL) -> URL? {
        URL(string: folder.absoluteString.replacingOccurrences(of: "file://", with: "shareddocuments://"))
    }
}

struct HandoffSheet: View {
    let game: GameEntry
    @Environment(\.dismiss) private var dismiss
    @State private var message: String?
    @State private var sharedScheme: String

    init(game: GameEntry) {
        self.game = game
        _sharedScheme = State(initialValue: UserDefaults.standard.string(forKey: HandoffLauncher.schemeKey(game.runtimeID)) ?? "")
    }

    private var config: HandoffConfig? { RuntimeRegistry.descriptor(for: game.runtimeID)?.handoff }
    private var appName: String {
        if let n = game.handoffAppName, !n.isEmpty { return n }
        return config?.appName ?? "the app"
    }
    private var folder: URL? { game.resolveURL() }

    var body: some View {
        NavigationStack {
            Form {
                Section("Game") {
                    Text(game.title).font(.headline)
                    if let exe = game.exeName { LabeledContent("Executable", value: exe) }
                    LabeledContent("Folder", value: folder?.lastPathComponent ?? "not set")
                }

                Section("In \(appName)") {
                    ForEach(Array((config?.steps ?? []).enumerated()), id: \.offset) { item in
                        Text("\(item.offset + 1). \(item.element)").font(.subheadline)
                    }
                    if let note = config?.note {
                        Text(note).font(.footnote).foregroundColor(.secondary)
                    }
                }

                if game.runtimeID == "madeira" {
                    Section("Play in the PortDeck-enabled Madeira build") {
                        Button("Request launch in Madeira") { requestMadeiraLaunch() }
                        Text("First export your PortDeck library, then import it in Madeira and explicitly associate this game with an existing Madeira entry. Madeira asks for confirmation and performs its normal JIT and launch checks. Configure game profiles, Wine and FEX using Madeira's own game details and settings. An unmodified Madeira build cannot process this request.")
                            .font(.footnote).foregroundColor(.secondary)
                    }
                }

                Section {
                    Button("Open \(appName)") { openApp() }
                    Button("Show folder in Files") { showInFiles() }
                        .disabled(folder == nil)
                    Button("Copy folder path") { copyPath() }
                        .disabled(folder == nil)
                }

                if game.runtimeID == "switch-native" {
                    Section("Native Switch builder") {
                        Button("Open nxnative source and build guide") {
                            guard let url = URL(string: "https://github.com/seedds/nxnative") else { return }
                            UIApplication.shared.open(url)
                        }
                        Button("Open Switch game compatibility list") {
                            guard let url = URL(string: "https://heyflorin.github.io/nx-game-list/") else { return }
                            UIApplication.shared.open(url)
                        }
                        Text("Build each supported title on an Apple-silicon Mac. The resulting IPA is a separate app and does not need JIT. MeloNX remains a different emulator and still requires JIT.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }

                if game.runtimeID == "melonx" {
                    Section("MeloNX resources") {
                        Button("Open official MeloNX website") {
                            guard let url = URL(string: "https://melonx.org/") else { return }
                            UIApplication.shared.open(url)
                        }
                        Button("Open MeloNX source and setup guide") {
                            guard let url = URL(string: "https://github.com/AzureDominus/melonx") else { return }
                            UIApplication.shared.open(url)
                        }
                        Text("Import your own keys, firmware, and game backups inside MeloNX. PortDeck does not bundle or transfer copyrighted Switch data.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }

                Section("URL scheme") {
                    TextField("scheme, without ://", text: $sharedScheme)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .onChange(of: sharedScheme) { value in
                            UserDefaults.standard.set(value, forKey: HandoffLauncher.schemeKey(game.runtimeID))
                        }
                    Text("To find an app's scheme, unzip its IPA and look in Payload/<App>.app/Info.plist under CFBundleURLTypes → CFBundleURLSchemes. If there is none, open the app from the home screen.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                if let message {
                    Section { Text(message).font(.footnote) }
                }
            }
            .navigationTitle("Play with \(appName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private func currentScheme() -> String {
        if let s = game.handoffScheme, !HandoffLauncher.clean(s).isEmpty { return HandoffLauncher.clean(s) }
        let saved = HandoffLauncher.clean(sharedScheme)
        return saved.isEmpty && game.runtimeID == "madeira" ? "madeira" : saved
    }

    private func requestMadeiraLaunch() {
        guard let url = HandoffLauncher.madeiraLaunchURL(for: game.id) else {
            message = "The launch request could not be prepared."
            return
        }
        UIApplication.shared.open(url) { ok in
            DispatchQueue.main.async {
                message = ok
                    ? "Request sent to iOS. Confirm it in the PortDeck-enabled Madeira build; opening a URL does not mean the game started."
                    : "Couldn't open Madeira. Install the PortDeck-enabled Madeira build and try again."
            }
        }
    }

    private func openApp() {
        let scheme = currentScheme()
        guard let url = HandoffLauncher.appURL(scheme: scheme) else {
            message = "Enter the app's URL scheme first, or open it from the home screen."
            return
        }
        UIApplication.shared.open(url) { ok in
            DispatchQueue.main.async {
                message = ok ? nil : "Couldn't open \"\(scheme)\". Check that the app is installed and the scheme is right."
            }
        }
    }

    private func showInFiles() {
        guard let folder,
              let url = HandoffLauncher.filesURL(for: folder) else {
            return
        }

        let accessed = folder.startAccessingSecurityScopedResource()

        UIApplication.shared.open(url) { ok in
            if accessed {
                folder.stopAccessingSecurityScopedResource()
            }

            DispatchQueue.main.async {
                message = ok
                    ? nil
                    : "Files couldn't open that folder. Try using the Files app to locate the original folder."
            }
        }
    }

    private func copyPath() {
        guard let folder else { return }
        let accessed = folder.startAccessingSecurityScopedResource()
        UIPasteboard.general.string = folder.path
        if accessed { folder.stopAccessingSecurityScopedResource() }
        message = "Folder path copied."
    }
}
