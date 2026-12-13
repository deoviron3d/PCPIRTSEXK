# PortDeck–Madeira native integration boundary

> Architecture decision for the pinned Madeira revision. The overlay includes a user-confirmed UUID-only custom-URL launch handoff. The patched Madeira IPA build passed for `8010d56`; later overlay changes and physical-device behavior remain unverified. The apps have not been merged.

## Decision

**Madeira is the execution host. PortDeck is a feature layer, not a second runtime host.**

The first integration should bring selected PortDeck library and management capabilities into Madeira's existing iOS application target. It must not embed the Madeira app inside PortDeck, load Madeira through PortDeck's custom `pd_*` C ABI, or create a second Wine/FEX/Metal/input lifecycle.

Pinned upstream: [Madeira `fbad430410b4075192166172447c859714726de9`](https://github.com/willfaust/Madeira/tree/fbad430410b4075192166172447c859714726de9).

## Ownership

| Concern | Sole owner | PortDeck integration rule |
|---|---|---|
| App/process and scene startup | Madeira `MadeiraApp` / `ContentView` | Attach feature UI to existing app lifecycle; do not create another app delegate or startup coordinator. |
| Game discovery and authoritative runtime library | Madeira `LibraryModel.shared` and existing discovery services | Map PortDeck records to stable Madeira identities; do not maintain a competing launchable-game catalogue. |
| Launch/preflight/session state | Madeira library/session lifecycle | Request launch through an upstream-supported entry point; observe state. Never start Wine directly from PortDeck UI. |
| FEX, Wine, wineserver, JIT and process cleanup | Madeira | PortDeck may present readiness and errors but cannot own or independently configure process lifetime. |
| Metal surface, frame presentation and display lifecycle | Madeira's process-lifetime Metal host | No second `CAMetalLayer`, renderer, or display poller. |
| Gamepad, hardware and touch input | Madeira's existing input owners | Do not register duplicate global handlers or forward duplicate events. |
| Global and per-game configuration | `MadeiraConfig` and `GameProfile` | Translate only explicitly supported settings; Madeira remains authoritative for config precedence and persistence. |
| Wine prefix and game storage | Madeira's storage/prefix services | Resolve paths through Madeira's existing storage model; do not assume PortDeck bookmarks are Wine-prefix paths. |
| Logs and session diagnostics | Madeira `LogStore` / `LogSummary` | Consume structured summaries/events where possible; redact before export; do not create a parallel raw-log collector. |
| PortDeck-specific metadata, compatibility evidence and presentation | PortDeck feature layer | Own only fields Madeira does not already authoritatively own. |

## Proposed app-layer contract

Implement only after the target/source overlay is established. Keep the service main-actor isolated because the upstream library and UI lifecycle are process-scoped.

Conceptual operations:

- `snapshot()` — return a read-only snapshot of Madeira build identity, runtime readiness, discovered games, active session, and last diagnostic summary. The current overlay now reports the running host bundle name/identifier, marketing version, build number, and pinned source revision; it does not claim JIT/game readiness.
- `matchLibraryEntry(portDeckID:metadata:)` — associate a PortDeck UUID and user metadata with an existing Madeira library entry; must be idempotent and must not duplicate games.
- `requestLaunch(madeiraEntryID:)` — ask Madeira's own library/session owner to launch a validated entry. Return a typed accepted/rejected result; no direct Wine invocation.
- `observeSession()` — expose Madeira-owned states such as idle, preparing, running, stopping, and failed, plus a stable session identifier when available. The current overlay only derives a read-only library-session label from Madeira UI fields; it is not a complete observer, does not establish game startup, and does not export state to PortDeck.
- `diagnosticSummary(sessionID:)` — return a privacy-filtered summary from Madeira's existing diagnostic pipeline.
- `applySupportedSettings(portDeckID:settings:)` — map only settings with a confirmed Madeira equivalent; report unsupported settings instead of silently approximating them.

The concrete Swift types and calls must be selected from the pinned upstream source at implementation time. These operation names are a design contract, **not existing Madeira APIs**. The current overlay adds `requestLaunch(portDeckID:)`, which resolves the explicit UUID association and submits the Madeira entry UUID through a handler registered by `ContentView`; that handler calls Madeira's existing `launchLibraryEntry(_:)`. The result means only that the request was handed to Madeira's flow, not that JIT, preflight, or game startup succeeded.

## Data and identity rules

1. Preserve the PortDeck game UUID as the PortDeck-side identity; store a stable Madeira entry identifier as a mapping, not as a replacement UUID. The current overlay implements an optional `portDeckID` on each Madeira entry and an explicit UUID-only association operation. It rejects duplicate PortDeck IDs and attempts to remap an already-associated Madeira entry; it never guesses by title or executable path.
2. Do not copy game binaries, saves, Wine prefixes, or executable contents between app containers.
3. Treat security-scoped bookmarks as PortDeck file access grants only; resolve and validate them through supported user actions and Madeira storage APIs.
4. Do not silently merge two games based only on display-name equality. Prefer canonical path/entry identity when Madeira exposes it; otherwise require an explicit user match.
5. Keep compatibility results as evidence records tied to exact game build, Madeira revision, device, iOS version, graphics route, settings, and test outcome.
6. Keep untested compatibility explicitly untested.

## Failure contract

Return typed, user-readable outcomes for: Madeira unavailable, unsupported upstream API, no matching library entry, ambiguous match, stale/unreadable source access, runtime not ready, launch rejected, session failed, and diagnostic data unavailable.

A PortDeck integration failure must not corrupt Madeira's own library/configuration or leave a partially started Wine session. Madeira owns cleanup after a launch request reaches its session manager.

## Explicitly prohibited

- Treating Madeira as a `NativeFrameworkRuntime` framework or inventing `pd_create` / `pd_start` exports.
- Starting a second Wine/FEX process, wineserver, render surface, frame poller, or global input listener.
- Writing parallel global/per-game config files that compete with `MadeiraConfig` / `GameProfile`.
- Bypassing Madeira's JIT, entitlement, signing, or readiness gates.
- Claiming game compatibility from metadata, build success, or a successful launch request alone.

## Implementation sequence and acceptance checks

1. Establish a maintained overlay/patch location that is applied to the pinned Madeira checkout by its build workflow; do not hand-edit an ephemeral checkout.
2. Inspect upstream target membership and identify the smallest safe app target insertion points.
3. Implement a read-only readiness/build/session snapshot first.
4. Add stable game identity mapping and duplicate-safe library reconciliation. The mapping implementation is present in the overlay and has passed patch-application validation; Madeira app compilation and persistence behavior remain unverified.
5. Add runtime identity/version reporting. The overlay now reads the running app's bundle metadata and reports the pinned Madeira source revision. This is identity reporting only, not a runtime installation manager or JIT/game readiness check; it still requires Madeira app compilation.
6. Route explicit PortDeck game launch requests into Madeira's existing `launchLibraryEntry(_:)` path. The overlay contains this bridge and patch-application validation passed (Actions run [49024479587](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49024479587)); app compilation and runtime behavior are pending.
7. Add supported settings mapping and diagnostic-summary observation.
8. Add focused unit/host checks, then run the Madeira build workflow.
9. Validate install, readiness, game launch, session cleanup, and graphics presentation on supported physical hardware before making device claims.

**Acceptance for this architecture task:** ownership, contract, prohibited patterns, data rules, and implementation order are documented and linked from the master roadmap. Runtime integration remains a separate unchecked task.
