# PortDeck master feature roadmap

> This is the complete product feature backlog. It is separate from [the engineering milestone roadmap](ROADMAP.md), which tracks verified project and release milestones. This document defines intended product scope and the default order of work.

**Priority rule:** When the user asks to "advance", "make an advancement", "continue development", or otherwise requests general progress without naming a feature, begin with the first unfinished item in the ordered phases below. Work on that item in small, reviewable steps. Do not skip ahead because another feature seems easier. Only change priority when the user explicitly names a different feature or changes the order.

**Completion rule:** A feature is not complete because it is listed, designed, or has code written. Mark it complete only after its acceptance checks and relevant build/test evidence are verified. Distinguish implemented, partially implemented, planned, experimental, and blocked work. Never claim physical-device or game compatibility without testing on the relevant device/game.

## Status key

- [x] Verified complete in the repository or by recorded test evidence.
- [ ] Planned or not yet verified.
- **Existing foundation / verify:** previously reported as present; inspect current source and tests before relying on it.
- **Research / experimental:** investigate feasibility before implementation or user-facing claims.

## Ordered implementation phases

### Phase 1 — Native Madeira foundation (first priority)

- [x] Map Madeira's real app lifecycle, runtime, game-launch, rendering, input, storage, settings, and configuration APIs. Source-level map: [MADEIRA_LIFECYCLE_INTEGRATION_MAP.md](MADEIRA_LIFECYCLE_INTEGRATION_MAP.md), pinned to Madeira `fbad430410b4075192166172447c859714726de9`. Physical-device behavior remains unverified.
- [x] Define a native PortDeck-to-Madeira integration boundary; see [MADEIRA_INTEGRATION_BOUNDARY.md](MADEIRA_INTEGRATION_BOUNDARY.md). This is an architecture contract only; runtime implementation and build/device validation remain outstanding.
- [ ] Integrate PortDeck's game library with Madeira's game discovery and launch lifecycle. Current branch-reconciliation evidence and safe per-file porting order are recorded in [PR9_RECONCILIATION_PLAN.md](PR9_RECONCILIATION_PLAN.md); PR #9 remains a separate draft targeting `main`, and no PR code has been copied to this branch. (Read-only discovery, UUID association, and a request bridge into Madeira's existing `launchLibraryEntry(_:)` path are implemented in the overlay; patch-application validation passed on commit `ccd7e826d568975a1a3874f7e2e628bdfab6eb24` (Actions run [49024479587](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49024479587)). Madeira app compilation/runtime validation and actual PortDeck UI integration remain outstanding. Because the apps have separate entry points and containers, the user-mediated JSON library handoff contract is documented in [PORTDECK_MADEIRA_LIBRARY_HANDOFF.md](PORTDECK_MADEIRA_LIBRARY_HANDOFF.md). PortDeck has a metadata-only version 1 JSON export model, a file-export action, and unit tests; its simulator tests, iOS Simulator build, iPhone app build, and unsigned IPA packaging passed on commit `915d321276225c8e712414ce296ff5d7975d1095` (Actions run [49026482158](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49026482158)). Madeira now has bounded version-1 JSON decoding, a file-import review screen, explicit one-to-one association selection, conflict validation, and a single-snapshot PortDeck UUID write in the overlay. Overlay patch application passed at commit `11a78f2f66205f2fe6947b6eb35172c9d70ae596` (Actions run [49027919998](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49027919998)); the subsequent decoder error-classification adjustment also passed overlay validation at commit `0fae69fa89142af0898867e63387188c948b2584` (Actions run [49028017073](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49028017073)). The latest PortDeck simulator tests/build and unsigned IPA packaging passed at commit `0b3191b0120c72a3cc8d79e6a13e020114a765d5` (Actions run [49028104676](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49028104676)); Madeira overlay patch application also passed at that commit (Actions run [49028104655](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49028104655)). The overlay now persists the imported descriptive metadata alongside the explicit PortDeck UUID association in the same library snapshot. The overlay now also exports a metadata-safe Madeira discovery snapshot through Madeira's native file exporter, with stable Madeira/PortDeck UUIDs, deterministic ordering, duplicate/invalid identity rejection, and a 10 MiB serialized-byte ceiling matching the target branch's current PortDeck import limit. Patch `0005-madeira-discovery-export.patch` applies after the existing import-review patch and passed overlay patch application plus Swift syntax parsing on commit `4e4efb204a787f7a17cdddd560bb3e2c02ec7938` (Actions run [50693582537](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/50693582537)). PortDeck now has a bounded version-1 decoder for this reverse discovery snapshot, with unit coverage for stable UUID decoding, unsupported formats/versions, empty payloads, duplicate identities, invalid titles, and the 10 MiB ceiling. The explicit review/association UI, full Madeira app compilation, and real device handoff remain outstanding. The latest patch, including ISO-8601 timestamp validation, passed overlay patch application and Swift syntax parsing on commit `11a3c4fba19ab427bacf2857dcc02668a072cb0f` (Actions run [49037399245](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49037399245)); the PortDeck simulator tests/build and unsigned IPA packaging also passed on that commit (Actions run [49037399228](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49037399228)). Dedicated importer behavior tests, full Madeira app compilation, and real device handoff remain outstanding.)
  Import decoder boundary coverage now includes the 1,000-record ceiling and the 500-character title boundary; this is decoder validation only and does not complete the outstanding PortDeck review/association UI or Madeira device handoff.\n- [ ] Add a Madeira runtime manager and version/pin reporting. (Initial read-only bundle/version/pinned-revision reporting is implemented in the overlay; app compilation and runtime validation remain outstanding.)
- [ ] Add installation and setup management for required runtime components.
- [ ] Detect missing dependencies and report actionable setup requirements.
- [ ] Add runtime initialization, readiness, shutdown, and failure handling.
- [ ] Integrate FEX execution configuration and Wine configuration where supported upstream.
- [ ] Add per-game Madeira profiles and persistent configuration.
- [ ] Add runtime logs and initial diagnostic collection.
- [ ] Preserve upstream license notices and pinned dependency revisions.
- [ ] Verify a minimal native launch path with build evidence, then device evidence when hardware is available.

**Exit criteria:** PortDeck can initialize and manage the pinned Madeira runtime through a documented native integration boundary; the app remains buildable and failure states are diagnosable.

### Phase 2 — Graphics infrastructure: DXMT and Vulkan

- [ ] Preserve and regression-test the existing DXMT path.
- [ ] Inspect and expose Madeira's actual Vulkan loader/configuration path.
- [ ] Validate MoltenVK integration on supported Apple hardware.
- [ ] Investigate KosmicKrisp availability and compatibility; do not assume it is production-ready.
- [ ] Investigate DXVK for applicable Direct3D 9/10/11 translation paths.
- [ ] Investigate VKD3D-Proton for applicable Direct3D 12 translation paths.
- [ ] Add per-game graphics backend selection only for backends verified to exist and work.
- [ ] Detect GPU/Metal capabilities and backend availability.
- [ ] Add safe backend fallback and clear unsupported-backend errors.
- [ ] Add graphics configuration profiles and backend-specific diagnostics.
- [ ] Add shader cache management and shader compilation diagnostics where supported.
- [ ] Benchmark rendering and validate graphics lifecycle on device.

**Exit criteria:** DXMT remains functional and each exposed Vulkan/translation route has a documented, tested capability boundary. These technologies are distinct and must not be presented as interchangeable.

### Phase 3 — Complete game installation and management

- [ ] Build a game installation manager.
- [ ] Add supported game import and download flows.
- [ ] Add a download queue with progress, pause/resume where supported, and retry handling.
- [ ] Add installation, update, uninstall, and storage-management flows.
- [ ] Verify downloaded/imported files with hashes and integrity checks.
- [ ] Detect incomplete, corrupt, or incompatible installations.
- [ ] Add safe user-confirmed repair/reinstall workflows for game files.
- [ ] Add game folder management and installation history.
- [ ] Register installed games in the unified library.
- [ ] Preserve safe ZIP extraction checks and test archive edge cases.

**Exit criteria:** Supported game sources can be imported/installed, verified, updated, uninstalled, and represented accurately in the library.

### Phase 4 — Compatibility and diagnostics

- [ ] Create an evidence-based compatibility database.
- [ ] Record game, device, iOS version, runtime version, graphics backend, settings, and test outcome.
- [ ] Add compatibility status and known-issue/workaround records.
- [ ] Add runtime, dependency, configuration, installation, and device-readiness checks.
- [ ] Add centralized diagnostics for Madeira, graphics, installation, and game launch.
- [ ] Collect structured logs and crash/failure summaries with privacy controls.
- [ ] Explain common errors in human-readable language.
- [ ] Add safe diagnostic export and diagnostic history.
- [ ] Separate untested, partially tested, and verified compatibility claims.

**Exit criteria:** users can see what was checked, what failed, relevant logs, and evidence-backed compatibility information without overstated guarantees.

### Phase 5 — Performance and memory

- [ ] Add CPU, GPU, memory, frame-rate, and frame-time monitoring where APIs permit.
- [ ] Add a performance HUD and per-game performance profiles.
- [ ] Improve memory allocation and memory-pressure handling.
- [ ] Add memory usage diagnostics and safe recovery behavior.
- [ ] Configure JIT only through supported runtime/device mechanisms.
- [ ] Add shader cache controls and performance measurements.
- [ ] Add battery and thermal reporting where available.
- [ ] Benchmark changes on supported physical hardware.
- [ ] **Research:** hybrid AOT + JIT execution with FEX; implement only if upstream architecture, licensing, device constraints, and benchmarks support it. AOT is not currently implemented or enabled.

**Exit criteria:** measurable improvements and reliable diagnostics on specified devices; no unsupported AOT/JIT claims.

### Phase 6 — Unified game library and game data

- [ ] Consolidate game discovery and library management.
- [ ] Add search, filtering, categories, favorites, and recently played views.
- [ ] Add game artwork, metadata, and custom entries.
- [ ] Add per-game runtime, graphics, and launch profiles.
- [ ] Track playtime where reliable.
- [ ] Add save backup and restoration with integrity checks.
- [ ] Add save version/history and manual import/export.
- [ ] Back up and restore game configuration.
- [ ] **Research:** cloud-save synchronization based on supported providers and game formats.

**Existing foundation / verify:** game library, search, persistent settings, runtime profiles, save backup/restore, and download queue have been previously reported. Inspect current source and tests before marking any of these complete.

**Exit criteria:** library and game-data workflows are integrated with the selected runtime and have tested persistence/recovery behavior.

### Phase 7 — Controller and touchscreen systems

- [ ] Add a touchscreen layout editor.
- [ ] Support configurable button placement, size, and virtual joystick layout.
- [ ] Add per-game control profiles and presets.
- [ ] Improve physical controller detection and mapping.
- [ ] Add sensitivity, dead-zone, and mapping controls.
- [ ] Add gyroscope input where supported.
- [ ] Add profile import/export.
- [ ] Validate input mapping and lifecycle across supported games/devices.

**Existing foundation / verify:** controller/touch controls and a performance HUD have been previously reported. Inspect current source and tests before marking these complete.

**Exit criteria:** layouts and mappings persist per game and behave correctly on tested devices/controllers.

### Phase 8 — Interface, accessibility, and branding

- [ ] Unify navigation and visual design across library, runtime, installation, compatibility, and diagnostics.
- [ ] Improve home, game detail, settings, and runtime-management screens.
- [ ] Add clear loading, progress, empty, warning, and error states.
- [ ] Improve accessibility, text sizing, and interaction clarity.
- [ ] Standardize icons, typography, and component behavior.
- [ ] Add official logo and branding only when supplied or explicitly authorized.

**Exit criteria:** a consistent, accessible interface exposes implemented features without implying unavailable capabilities.

### Phase 9 — Advanced research and release readiness

- [ ] Research further runtime integrations (including Iridium, Playport, MeloNX, Native Switch, and custom handoff) against their actual licensing, APIs, and iOS feasibility before committing to support.
- [ ] Research additional compatibility and performance techniques.
- [ ] Evaluate cloud saves and advanced synchronization.
- [ ] Complete unit, integration, regression, archive-safety, and runtime smoke tests.
- [ ] Verify simulator builds and artifacts.
- [ ] Complete signing, provisioning, and physical-device installation testing.
- [ ] Test representative Windows games and publish results in the compatibility database.
- [ ] Audit third-party licenses and notices.
- [ ] Complete installation, troubleshooting, and release documentation.

**Exit criteria:** reproducible release build, documented signing/installation, tested device/game matrix, diagnostics, and complete legal notices.

## Cross-phase engineering requirements

- Inspect current code and upstream APIs before changing implementation.
- Use one focused task and one reviewable change at a time.
- Preserve the canonical `PortDeck-0.4.zip` input and regenerate the `PortDeck/` mirror through its workflow; do not edit the mirror as the sole source.
- Keep the Madeira upstream revision pinned unless an explicit, tested upgrade is planned.
- Keep DXMT working while introducing and testing Vulkan paths.
- Run the narrowest relevant checks, then the applicable GitHub Actions workflow.
- Inspect diffs, logs, and artifacts; record exact evidence.
- Do not remove validation or safety checks to obtain a green build.
- Do not reintroduce the removed automatic code-repair workflow.
- Never equate a successful build/IPA archive with signing, physical installation, game launch, or game compatibility.
- Maintain `PROJECT_CONTEXT.md` and the engineering milestone roadmap when architecture or verified status changes.

## How to select the next task

When asked for general advancement, select the first unchecked task in Phase 1, then proceed in listed order. Break large bullets into small implementation tasks and complete their acceptance checks before moving on. If a task is blocked by missing hardware, upstream support, credentials, or user input, document the blocker and continue only with the next unblocked subtask in the same phase. Do not jump to a later phase unless the user explicitly asks.
