# PortDeck master feature roadmap

> This is the complete product feature backlog. It is separate from [the engineering milestone roadmap on the development branch](https://github.com/deoviron3d/PCPIRTSEXK/blob/9714c367eb1c9524fea192848b7f1609631f868d/docs/ROADMAP.md), which tracks verified project and release milestones. This document defines intended product scope and the default order of work.

**Priority rule:** When the user asks to "advance", "make an advancement", "continue development", or otherwise requests general progress without naming a feature, begin with the first unfinished item in the ordered phases below. Work on that item in small, reviewable steps. Do not skip ahead because another feature seems easier. Only change priority when the user explicitly names a different feature or changes the order.

**Completion rule:** A feature is not complete because it is listed, designed, or has code written. Mark it complete only after its acceptance checks and relevant build/test evidence are verified. Distinguish implemented, partially implemented, planned, experimental, and blocked work. Never claim physical-device or game compatibility without testing on the relevant device/game.

> **This working branch:** copied from the development branch at `9714c367eb1c9524fea192848b7f1609631f868d`. Historical CI results from that branch do not verify changes on this branch. See [Phase 1 status](PHASE1_MADEIRA_STATUS.md) for the current implementation and evidence. Do not mark a task complete until its acceptance checks pass here.

## Status key

- [x] Verified complete in the repository or by recorded test evidence.
- [ ] Planned or not yet verified.
- **Existing foundation / verify:** previously reported as present; inspect current source and tests before relying on it.
- **Research / experimental:** investigate feasibility before implementation or user-facing claims.

## Ordered implementation phases

### Phase 1 — Native Madeira foundation (first priority)

- [x] Map Madeira's real app lifecycle, runtime, game-launch, rendering, input, storage, settings, and configuration APIs. Source-level map: [MADEIRA_LIFECYCLE_INTEGRATION_MAP.md](MADEIRA_LIFECYCLE_INTEGRATION_MAP.md), pinned to Madeira `fbad430410b4075192166172447c859714726de9`. Physical-device behavior remains unverified.
- [x] Define a native PortDeck-to-Madeira integration boundary; see [MADEIRA_INTEGRATION_BOUNDARY.md](MADEIRA_INTEGRATION_BOUNDARY.md). This is an architecture contract only; runtime implementation and build/device validation remain outstanding.
- [ ] Integrate PortDeck's game library with Madeira's game discovery and launch lifecycle. **Partial, not device verified:** this branch contains metadata-only file handoffs with review, UUID association, and a user-confirmed launch request routed through Madeira's existing launch flow. Discovery is not live; launch success is not reported back to PortDeck. The importer file read is capped before decoding; export compatibility, size, and artwork-privacy checks have Foundation-only host test coverage. At commit `8010d56`, native Swift contract checks and PortDeck simulator tests and unsigned builds passed in CI; later changes need new validation. Swift/WASI host checks are not an iOS build. See [handoff contract](PORTDECK_MADEIRA_LIBRARY_HANDOFF.md) and [Phase 1 status](PHASE1_MADEIRA_STATUS.md). A patched Madeira IPA build passed for `8010d56`, and PortDeck Xcode tests/builds and overlay contract CI passed for `bd48f42`; later changes and the device handoff remain unverified.
- [ ] Add a Madeira runtime manager and version/pin reporting. **Partial:** the overlay reads and displays the host bundle version, build, identifier, and pinned source revision; absent or empty values are reported as unknown. The overlay now also derives an observational library-session label from Madeira-owned fields; its pure mapping passed a Swift/WASI host test. This is not a runtime lifecycle manager or a proof of game startup, and current Xcode compilation and device validation remain outstanding.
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
- Maintain [Phase 1 status](PHASE1_MADEIRA_STATUS.md) and this roadmap when architecture or verified status changes.

## How to select the next task

When asked for general advancement, select the first unchecked task in Phase 1, then proceed in listed order. Break large bullets into small implementation tasks and complete their acceptance checks before moving on. If a task is blocked by missing hardware, upstream support, credentials, or user input, document the blocker and continue only with the next unblocked subtask in the same phase. Do not jump to a later phase unless the user explicitly asks.


## Live progress tracker — 2026-12-12

**Engine progress: 25% (provisional baseline estimate).** This is a planning estimate, not a test-derived score. It will only increase when implementation is verified against the relevant acceptance checks; a build, patch application, or code presence alone does not count as end-to-end completion.

| Engine milestone | Current status |
|---|---|
| Phase 1 — Native Madeira foundation | Partial: library metadata handoff, UUID association, confirmed launch request, and observational runtime identity/readiness reporting exist. Runtime lifecycle and setup are incomplete. |
| Phase 2 — Graphics infrastructure | Planned / not yet verified on device. Preserve DXMT; validate Vulkan and translation backends before exposing them as working options. |
| Phase 5 — Performance and memory | Existing PortDeck foundations require source/test audit; no end-to-end Madeira performance integration is verified. |
| Physical-device execution | Not verified: no documented signed install, JIT-ready session, or representative Windows-game launch result. |

**Progress rules**
- Keep implementation, automated tests, full Madeira build, signed installation, physical-device launch, and game compatibility as separate evidence levels.
- Do not mark Phase 1 complete until Madeira runtime setup, dependency handling, initialization/readiness/shutdown, supported FEX/Wine configuration, per-game profiles, and runtime-connected diagnostics meet acceptance checks.
- Keep Madeira pinned to `fbad430410b4075192166172447c859714726de9` unless a separately reviewed upgrade is approved.
- The expensive Madeira IPA workflow is manual-dispatch only. Documentation-only changes must not modify engine sources, overlay patches, build workflows, or the upstream pin.
- Record each future progress change with the commit, workflow run, test result, and any device/game evidence that supports it.
