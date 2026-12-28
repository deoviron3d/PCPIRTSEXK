# Native Madeira integration plan

This document records the first source-level investigation for bringing Madeira into PortDeck. It distinguishes existing upstream capabilities from work PortDeck still needs. It is not a claim that native integration or physical-device compatibility is complete.

## Source pins inspected

- Madeira repository: https://github.com/willfaust/Madeira
- Revision inspected: `fbad430410b4075192166172447c859714726de9`
- PortDeck source branch inspected: `integration/madeira-engine-foundation`
- PortDeck project archive: `PortDeck-0.4.zip` (canonical app-source input); `PortDeck/` is its generated mirror.

## Architecture finding: Madeira is an app, not an embeddable runtime framework

Madeira's upstream README describes a complete iOS application. Its runtime combines FEX-Emu, Wine ARM64EC, DXMT, Madeira's D3D12 implementation, iOS display/input/audio integration, JIT setup, and a game library. Its application code owns a process-wide Metal presentation host and the Wine launch lifecycle.

PortDeck's `NativeFrameworkRuntime` is a different integration contract: it loads a signed embedded `.framework` exporting PortDeck's custom C ABI (`portdeck_runtime.h`). The pinned Madeira source does not advertise or export that ABI. Loading Madeira as if it were such a framework would be incorrect and unsafe.

**Chosen integration direction:** use Madeira's native iOS application/runtime as the execution host, then bring selected PortDeck library, organization, and user-experience features into that host in small, build-tested steps. Do not attempt to load the whole Madeira app inside PortDeck or invent a C ABI bridge. Keep the current PortDeck app and Madeira build independently buildable until the integration spike proves a stable shared app target.

## Graphics finding: Vulkan exists upstream; DXMT remains the default

The pinned Madeira source already contains both graphics families:

- DXMT is the default Direct3D 9/10/11-on-Metal route.
- The default Direct3D 12 path is Madeira's own Metal implementation.
- Vulkan is opt-in for x64 Windows programs and is backed by Wine's Vulkan loader plus a selected iOS Vulkan library.
- The documented Vulkan library values include `moltenvk`, `kosmickrisp`, `off`, and a library path.
- The existing settings catalog has a `Vulkan routes` category with per-session/per-game choices for `vulkan`, `d3d11` (DXMT default or experimental DXVK on Vulkan), and `d3d12` (Madeira D3D12 default or vkd3d-proton on Vulkan).
- The Vulkan backend documentation describes dynamic MoltenVK/KosmicKrisp and an optional static MoltenVK path. The static path has its own build and host checks.
- The upstream catalog explicitly marks DXVK and vkd3d-proton routes as experimental / not device-tested at the inspected revision.

Do not replace DXMT or switch Vulkan on globally. Preserve the existing defaults and make graphics selection explicit, per-game where supported, with warnings and diagnostic evidence for experimental routes.

## Installation and readiness finding

The pinned Madeira README requires iOS 26 or later for reliable operation, JIT, and sideloading with an Apple ID. Its documented first-run process enables JIT and checks JIT and Memory+ readiness before game launch. A free Apple ID signing profile expires after seven days and must be refreshed with the signing installer. Madeira includes first-run onboarding, JIT setup, signing refresh support, and entitlement/signing checks.

The current PortDeck workflow produces an **unsigned** IPA. This does not satisfy Madeira's installation requirements by itself. PortDeck must not label an unsigned archive as installable or claim that it can install another app on the user's device. A supported user-controlled sideload/signing flow and real device verification remain required.

## Compatibility and diagnostics finding

PortDeck already contains:
- A per-game compatibility record model and editor.
- Runtime preflight checks for unknown runtimes, hand-off-only runtimes, and embedded framework names.
- A diagnostics event store/export.
- Save backup and download management.

Madeira already contains:
- Device, signing, JIT, memory, and entitlement checks.
- First-run setup and readiness UI.
- Session logging and log rotation.
- A per-session log summary that extracts likely failure causes.
- Per-game configuration and a generated settings catalog.
- Host-side checks for Vulkan opt-in, Vulkan surface lifecycle, static backend behavior, graphics loader pinning, and diagnostics.

The next work is therefore integration and gap-closing, not duplicating these systems. PortDeck compatibility records must be linked to exact Madeira revision, device/iOS version, selected graphics route, and actual test evidence. A game must remain `Untested` until a reproducible launch/play test is recorded. Diagnostic exports must remain opt-in or clearly disclose their contents, redact credentials/tokens, and never include game binaries or save data.

## Initial CI improvement in this branch

Before the full Madeira IPA build, the workflow now runs these existing upstream host checks:

1. `tests/host/check-vulkan-opt-in.py`
2. `tests/host/check-vulkan-surface.py`
3. `tests/host/check-graphics-pin.py`

These are source/host checks, not GPU, UIKit, physical-device, or gameplay tests. Their purpose is to catch regressions in the Vulkan opt-in gate, iOS Metal surface lifetime, and graphics-DLL loader pinning before spending hours on the full build.

## Implementation sequence and acceptance criteria

### Stage 1 — Establish a native integration boundary

**Decision:** the boundary is specified in [`MADEIRA_INTEGRATION_BOUNDARY.md`](MADEIRA_INTEGRATION_BOUNDARY.md). Madeira remains the native app/runtime host; PortDeck features enter through a narrow app-layer adapter and observe Madeira-owned lifecycle state. This closes the architecture-definition task, not the implementation acceptance criteria below.

- [ ] Keep Madeira's upstream source pin reproducible.
- [ ] Create a documented integration overlay/patch area in PortDeck rather than editing the fetched upstream checkout by hand.
- [ ] Identify the minimum Madeira app screens and models needed to host PortDeck library/metadata/compatibility features.
- [ ] Build a minimal integration spike without changing the runtime launch path.
- [ ] Preserve the standalone PortDeck and Madeira build workflows.

**Accept when:** the integration branch builds the unmodified pinned Madeira app plus the smallest isolated PortDeck feature slice, with no invented ABI and no regression to either baseline.

### Stage 2 — Graphics route selection and Vulkan verification

- [ ] Keep DXMT and Madeira D3D12 as defaults.
- [ ] Surface the existing Vulkan/MoltenVK/KosmicKrisp and optional DXVK/vkd3d-proton settings with accurate experimental labels.
- [ ] Confirm per-game settings override global settings as upstream intends.
- [ ] Run host checks and the full engine build.
- [ ] Validate real Vulkan enumeration, surface creation, presentation, and game launch on a supported physical device before marking any route supported.

**Accept when:** a tested game can select a graphics route, logs identify the actual route used, and fallback/default behavior remains intact.

### Stage 3 — Installation and readiness

- [ ] Document supported iOS/device requirements from the pinned Madeira revision.
- [ ] Verify signing and required entitlements on the actual installed app.
- [ ] Provide user-controlled sideloading instructions; do not embed credentials or automate Apple ID signing without a secure, explicit design.
- [ ] Check JIT, debugger attachment, Memory+, and any device-dependent extended VA capability.
- [ ] Test install, first launch, update, signing expiry/reinstall, and data retention on a physical device.

**Accept when:** a clean install can reach a clearly reported ready/not-ready state, and the failure screen identifies actionable causes.

### Stage 4 — Compatibility and diagnostics

- [ ] Define a compatibility record schema including app/engine revision, device model, iOS version, game build, graphics route, test date, and reproducible result.
- [ ] Distinguish untested, boots, reaches menu, playable, playable with issues, and broken.
- [ ] Import or link Madeira's session summary and relevant logs without copying game content or saves.
- [ ] Redact credentials, URL tokens, account identifiers, and sensitive paths before export.
- [ ] Add tests for schema migration, redaction, export contents, and evidence-based status changes.

**Accept when:** every compatibility claim can be traced to a recorded test environment and diagnostics can be safely shared.

## Explicit non-claims

- No native PortDeck/Madeira UI merge is complete yet.
- No Madeira C ABI adapter exists or is assumed.
- No Vulkan gameplay path is claimed as device-tested.
- No signed IPA, physical installation, or game-compatibility result is inferred from CI archive success.
- AOT is not implemented or enabled.


## Read-only library discovery overlay — first implementation slice

The feature branch now owns a maintained overlay under `MadeiraOverlay/`. Its first patch
(`patches/0001-read-only-library-snapshot.patch`) adds
`PortDeckMadeiraLibraryAdapter.snapshot()` to Madeira's existing `Library.swift`
compilation unit.

The patch was authored against the pinned upstream source after inspecting the actual
`LibraryEntry` and `LibraryModel` definitions:

- Madeira's authoritative entry identity is `LibraryEntry.id` (UUID).
- The display name is `title`.
- The executable path is `relativePath`, relative to Madeira's Wine `drive_c`.
- Architecture is represented by `bits` (32, 64, or 0 when unknown).
- Last-played evidence is `lastPlayed`.

The adapter returns a read-only snapshot of those fields. It does not write the Madeira
library, copy files, resolve PortDeck bookmarks, merge entries by title, or start a game.
PortDeck's own UUID must remain a separate identity with an explicit mapping to Madeira's
UUID in a later reconciliation slice.

The manual Madeira engine workflow now checks the pinned revision and runs
`git apply --check` before applying this patch. This change does not automatically
start the expensive engine build. The adapter is **not yet compile-verified**; the next
acceptance step is a manually requested Madeira build, followed by focused tests and then
an explicit consumer/reconciliation design. The standalone PortDeck target cannot call
this Madeira app-target adapter directly.
