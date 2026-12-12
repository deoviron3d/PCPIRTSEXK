# Madeira native application lifecycle and integration map

> Source-level investigation for the first unchecked task in Phase 1 of the master feature roadmap. This records the pinned upstream implementation; it is not a claim that PortDeck and Madeira have been merged or that a physical-device launch has been tested.

## Reproducible sources

- Madeira: [willfaust/Madeira at fbad430410b4075192166172447c859714726de9](https://github.com/willfaust/Madeira/tree/fbad430410b4075192166172447c859714726de9)
- PortDeck feature branch: `feature/native-madeira-vulkan-diagnostics`
- PortDeck app source: generated `PortDeck/` mirror from canonical `PortDeck-0.4.zip`; do not edit the mirror as the sole source.
- Madeira upstream is a full iOS app/runtime stack, not a reusable embedded framework exposing PortDeck's custom C ABI.

## Lifecycle map

| Stage | Madeira owner / entry point | Observed responsibility | PortDeck integration implication |
|---|---|---|---|
| Process start | `MadeiraApp.init()` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/MadeiraApp.swift) | Establishes process-wide defaults, pointer setup, screen resolution, signing account handoff, profile unification, background work, and optional cached Steam library refresh. | Any shared initialization must be idempotent and ordered before runtime/library consumers. Do not duplicate process-global setup in a game-launch callback. |
| Scene creation | `MadeiraApp.body` / `ContentView` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/MadeiraApp.swift) | On appearance mounts external drives, starts gamepad and hardware input, restores JIT shortcut state, installs Wine Gecko, starts achievement watching, and installs help integration. URL routing handles JIT return, game setup, and play shortcuts. | PortDeck screens should attach to the existing scene lifecycle, not create a second app/window/runtime owner. Preserve URL routing and startup ordering. |
| UI readiness | `ContentView.onAppear` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/ContentView.swift) | Installs trap handling; checks/logs entitlements; logs build/device state; starts diagnostics; performs offline and Dock cleanup; prepares reset baseline. | Readiness should consume Madeira's existing checks and report their results, not invent a parallel JIT/entitlement state. |
| Library state | `LibraryModel.shared` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/Library.swift) | Owns library entries, selected/current game, active entry, launch/preparation/error state, session UI, controls, display mode, and session polling. | The native integration boundary should adapt PortDeck metadata/settings to Madeira's model rather than starting a second independent Wine session manager. |
| Game preparation | `ContentView.launchLibraryEntry` and `startLibraryEntry` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/ContentView.swift) | Enforces one-session/process rules, validates executable/profile, performs JIT and cloud-save gates where applicable, applies game configuration, and prepares session logging. | Route launch requests through Madeira's existing launch orchestration. Never call low-level Wine entry points directly from a PortDeck view. |
| Runtime start | `runWineFullSequence`, `startWineserver`, `startWineProcess` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/ContentView.swift) | Checks debugger/JIT readiness, coordinates storefront/session state and controllers, migrates config, starts the wineserver and then calls `wine_process_start` using the Documents/wine prefix. | The runtime is process-hosted. A PortDeck adapter must use a narrow, explicit Swift-level launch service or upstream-supported seam; it must not pretend Wine is a separately launchable child process. |
| Running session | `LibraryModel.begin/poll/finish` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/Library.swift) | Begins session state, applies controls/display settings, starts a 0.5-second poll, watches frame/surface presentation and Wine process/server state, handles quit/timeout, and restores library state at finish. | PortDeck must observe lifecycle events; it must not run its own competing polling loop or tear down Madeira-owned process state. |
| Rendering | `MetalHostView.shared`, `MetalBackedView`, `madeira_display_set_layer` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/ContentView.swift) | Uses one process-lifetime CAMetalLayer registered with the native display shim. The layer is shared with DXMT/Vulkan presentation integration and must not be casually recreated. | Keep Madeira's render surface owner and lifecycle intact. PortDeck UI can host/coordinate around the existing surface, not supply a second unrelated layer to Wine. |
| Input | `GamepadInput`, `HardwareInput`, `TouchControlsModel`, `TouchControlsHost` — [source](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/MadeiraApp.swift) | Input managers start at scene appearance; session start reserves controller state and applies per-game touch/controller profiles; hardware keyboard/mouse and touch routes feed Wine. | PortDeck controls should map to Madeira's existing input/profile models and avoid registering duplicate global handlers. |
| Persistent configuration | `MadeiraConfig` and `GameProfile` — [MadeiraConfig](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/MadeiraConfig.swift), [GameProfiles](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/GameProfiles.swift) | Global `madeira.cfg` lives in Documents; per-game settings are stored under Application Support/GameConfigs and selected through `MADEIRA_CFG_GAME`. Per-game settings are applied for the launch and override global values according to upstream rules. | PortDeck settings need a deliberate field mapping and migration policy. Do not write competing config files or overwrite unknown upstream keys. |
| Game data / prefix | Madeira library and Wine prefix | Windows executables are resolved under the Documents `wine/drive_c` prefix; the prefix is used by Wine and game/storefront integrations. | PortDeck game records should reference validated prefix-relative paths/bookmarks. Do not assume PortDeck's imported external-folder bookmark is automatically a Wine prefix path. |
| Diagnostics | `LogStore`, `LogSummary`, `DeviceLoadDiagnostics` — [LogStore](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/LogStore.swift), [LogSummary](https://github.com/willfaust/Madeira/blob/fbad430410b4075192166172447c859714726de9/app/Madeira/LogSummary.swift) | Collects Swift/native/Wine/FEX/DXMT output, rotates/tails logs, creates per-session summaries, and preserves a last-game log. | PortDeck should consume structured summary/events through a privacy-aware adapter; do not duplicate the log tailer or export raw secrets/game data. |

## Key architectural conclusions

1. **Madeira is the execution host.** Its `@main MadeiraApp`, SwiftUI scene, process-global services, Wine lifecycle, and Metal host own the runtime. It is not an embeddable framework.
2. **PortDeck's current native framework contract is incompatible.** `NativeFrameworkRuntime` expects a signed embedded framework exporting `pd_create`, `pd_start`, and the PortDeck C ABI. The pinned Madeira app does not provide that ABI. Do not load Madeira through this class or invent a shim that bypasses its lifecycle.
3. **One Wine session is process-scoped.** Madeira guards against concurrent/repeated sessions and can require an app restart between sessions. PortDeck must respect that rule.
4. **The render surface is process-lifetime state.** Madeira's singleton CAMetalLayer is registered with native graphics shims; recreating or replacing it risks breaking swapchains.
5. **Configuration is layered.** Global `madeira.cfg` and per-game `GameProfiles` have defined precedence. PortDeck needs a mapping layer, not an independent source of truth for Madeira runtime switches.
6. **Readiness is more than an IPA.** JIT/debugger state, entitlements, Memory+, signing, and device conditions are checked at runtime. An unsigned CI IPA does not prove readiness.
7. **Diagnostics already exist upstream.** Integrate with LogStore/LogSummary and redact before export rather than building a second unrelated logging pipeline.

## PortDeck-to-Madeira boundary proposed for the next task

Use a small, main-actor-isolated Swift integration layer inside the Madeira app target. Its responsibilities should initially be limited to:

- Translate a PortDeck game/library record into a validated Madeira library entry or a supported existing launch request.
- Read and display Madeira's current readiness and runtime/build identity without taking ownership of JIT or Wine.
- Observe Madeira's session state and diagnostic summary.
- Map only explicitly supported PortDeck per-game settings to Madeira's existing configuration/profile model.
- Return typed success/failure states to PortDeck UI; never expose raw Wine process control to views.

Do **not** begin by copying all PortDeck sources into upstream or by modifying FEX/Wine/DXMT. First prove the smallest app-level integration seam against the pinned revision.

## Relevant PortDeck-side existing pieces

The generated PortDeck source mirror contains:

- `PortDeckApp.swift`: SwiftUI app entry point.
- `GameRuntime.swift`: generic runtime protocol.
- `LibraryStore.swift` and `Models.swift`: persistent game records and per-game UI settings.
- `NativeFrameworkRuntime.swift`: signed embedded-framework loader for PortDeck's own `pd_*` ABI.
- `portdeck_runtime.h`: definition of that custom ABI.

These are useful product/data concepts, but the generic `GameRuntime` / `NativeFrameworkRuntime` contract must not be mistaken for Madeira's native lifecycle.

## Validation boundary

Source inspection and existing host checks can establish API ownership and compile-time contracts. They cannot prove:

- JIT/debugger attachment on a real device;
- signing/entitlement readiness after installation;
- Metal/Vulkan presentation on the target GPU;
- physical controller/touch behavior during a game;
- successful launch or playability of a Windows title.

Those require the corresponding build and physical-device/game tests.

## Source inventory inspected

- `MadeiraApp.swift`, `ContentView.swift`, `Library.swift`, `DockGameSession.swift`, `DockStartProgram.swift`, `DockStartScreen.swift`
- `MadeiraConfig.swift`, `GameProfiles.swift`
- `LogStore.swift`, `LogSummary.swift`
- `HardwareInput.swift`, `IOSDisplayShim.h`, `IOSDisplayShim.m`, `ExternalStorage.swift`
- PortDeck `PortDeckApp.swift`, `GameRuntime.swift`, `LibraryStore.swift`, `Models.swift`, `NativeFrameworkRuntime.swift`, and `portdeck_runtime.h`

All Madeira source references above are pinned to `fbad430410b4075192166172447c859714726de9`.
