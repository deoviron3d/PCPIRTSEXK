# PortDeck product-side development track

> Parallel workstream for PortDeck's app, library, management, and presentation layers. This track must not modify Madeira's pinned source, runtime lifecycle, Wine/FEX, graphics loader, or engine build workflow unless a later task explicitly proves an engine-side change is required.

## Scope requested

1. Game library design and organization.
2. Downloads, queues, and installation interface.
3. Game artwork and metadata.
4. Favorites, search, and filters.
5. Controller layout editor and UI.
6. Save-management interface.
7. Performance dashboard presentation.
8. Navigation and overall appearance.
9. Compatibility database and reporting interface.

## Source-of-truth and build constraints

- `PortDeck/` is the editable Xcode source tree and the source of truth for app-side changes.
- `PortDeck-0.4.zip` is the synchronized project archive consumed by the ZIP build workflow.
- Make focused edits directly to files under `PortDeck/`. Then manually run `.github/workflows/package-portdeck-source.yml` on the same branch to validate the project, package the source tree, verify archive round-trip equality, and commit the updated ZIP.
- Do not hand-edit the ZIP or make archive-only changes. The packaging workflow is the single supported path for regenerating it.
- Keep Madeira as a separate engine workstream. App-only SwiftUI, data-model, presentation, and management changes should use the PortDeck build/test workflow, not the expensive Madeira engine build.
- Preserve existing persistence compatibility. New Codable fields must have safe defaults so existing library JSON continues to load.
- Keep user data safe: destructive uninstall, restore, repair, and delete actions require explicit confirmation and must not silently remove saves.
- Artwork/metadata providers must be optional, cacheable, and resilient to offline use. Do not invent game compatibility claims.
- Do not add a logo or third-party assets without authorization and appropriate licensing.

## Current source inspection (feature branch)

The existing source mirror contains partial foundations, not completed product features:

- `LibraryView.swift`: game list, title/metadata search, favorites-only toggle, category filter, recency sorting, artwork thumbnails with offline/missing-art fallback, and per-game metadata editor.
- `Models.swift`: `GameEntry` now persists favorite, category, tags, artwork reference, developer, release year, and summary; decoding supplies defaults for legacy records and normalizes category/tags.
- `LibraryStore.swift`: JSON persistence with atomic writes, legacy-tolerant decoding, and corruption recovery; metadata updates use the existing store.
- `ManagementView.swift`: compatibility, saves, downloads, and diagnostics tabs. Download queue presentation includes state counts, status icons, host/filename, timestamps, progress, filters, retry/cancel, and export. Compatibility reports now capture game build, device, iOS version, runtime, graphics backend, settings summary, notes, and update date; list rows surface the recorded environment and last-updated date.
- `PlatformServices.swift`: the download queue already persists its index, validates HTTP(S) URLs and optional SHA-256, performs sequential downloads, and supports retry/cancel. It does not implement pause/resume or package-specific installation, so the UI does not claim those capabilities.
- `TouchLayout.swift`, `PlayerModel.swift`, and `TouchOverlayView.swift`: per-game normalized layouts, drag-to-move controls, resize selection, reset, and persistence are already present in the player flow; a dedicated editor/preview outside an active player session remains a possible refinement.
- `PerfMonitor.swift`: FPS, frame time, CPU, memory footprint, thermal state, and adaptive render-scale data foundation.
- `PortDeckTests.swift`: model decoding, settings, touch-layout, diagnostics-redaction, runtime preflight, and performance logic tests already exist.

These observations were made from the editable source tree. The packaging workflow now provides a repeatable source-to-ZIP path; feature completion still requires focused tests and build evidence.

## Implementation order

### Track A — Library foundation
- Add backward-compatible game metadata fields: favorite, category/tags, artwork reference/cache key, and optional descriptive metadata.
- Add library sorting, favorites, category filters, runtime filters, and search across appropriate metadata.
- Build a clear library presentation with empty/loading/error states and accessible game rows/cards.
- Acceptance: legacy library JSON decodes unchanged; edits persist across relaunch; search/filter/sort combinations are deterministic and tested.

### Track B — Installation and downloads
- Refine queue rows and installation status/progress presentation around the existing queue implementation.
- Add clear queued/downloading/verifying/installed/failed/paused states only where the underlying operation truly supports them.
- Add safe retry/cancel/resume semantics and installation history.
- Acceptance: progress is truthful, state survives supported interruptions, and no UI claims pause/resume when the downloader cannot do it.

### Track C — Artwork and metadata
- Define provider-neutral metadata/artwork records and cache behavior.
- Support manual correction and local/offline fallback.
- Acceptance: no required network dependency for opening the library; invalid/missing artwork degrades gracefully; metadata never overwrites user edits without consent.

### Track D — Controller editor
- Build on the existing normalized `TouchLayout` and `LayoutStore`.
- Add an interactive preview/editor, move/resize controls, reset, and per-game save.
- Acceptance: normalized coordinates remain valid across device sizes; duplicate IDs and invalid values are rejected/sanitized; editor changes persist.

### Track E — Saves
- Improve the existing save backup/restore interface with clear source, destination, timestamp, integrity, and restore confirmation.
- Acceptance: backup integrity is checked; restore preserves/reports the prior state where possible; destructive operations are explicit.

### Track F — Performance presentation
- Present existing `PerfMonitor` readings in a compact dashboard and optional in-game HUD.
- Clearly distinguish measured values from unavailable metrics; do not invent GPU readings if no supported provider exists.
- Acceptance: sampling lifecycle is bounded to relevant screens/sessions and UI remains responsive.

### Track G — Compatibility reporting
- Improve the existing compatibility store/editor into evidence-backed game reports.
- Include game/build identity, device, iOS, runtime revision, graphics route, settings, date, and test outcome where known.
- Distinguish untested, reported, partially tested, and verified; include known issues and workarounds.
- Acceptance: missing evidence is shown as unknown, never silently promoted to playable/verified.

### Track H — Navigation and visual system
- Consolidate navigation and shared visual components after the main feature screens stabilize.
- Standardize typography, spacing, iconography, progress/error/empty states, accessibility labels, and appearance.
- Acceptance: all screens remain reachable, navigation state is predictable, and UI communicates actual feature availability.

## Required workflow for each small task

1. Inspect the exact implementation and tests under `PortDeck/`.
2. Make one focused change directly in the editable source tree.
3. Run focused validation/tests.
4. Manually dispatch `.github/workflows/package-portdeck-source.yml` to regenerate `PortDeck-0.4.zip` and verify that extracting it reproduces `PortDeck/` exactly.
5. Run the PortDeck ZIP build workflow when the change is ready for full build validation; do not start the Madeira engine workflow for app-only changes.
6. Review the diff, test logs, and artifact; record the commit and evidence.
7. Update the master roadmap only when the relevant acceptance checks pass.

## Current status

- Product-side work is being performed directly in `PortDeck/` on `feature/native-madeira-vulkan-diagnostics`; the Madeira engine source and build workflow were not changed by these app-side tasks.
- Library foundation changes are committed: metadata fields, favorites, category/tags, artwork reference, developer, release year, summary, metadata editor, favorites/category filters, expanded search, and artwork thumbnails with graceful fallback.
- Added tests for legacy metadata defaults, metadata round-trip, and normalized tags. The lightweight `Validate PortDeck source` workflow passed for commit `19f4e580296d4975c3b87284f37bdff170161f01` (run `49002156840`). This is static project/Swift syntax validation, not a full Xcode build or device test.
- Download management UI was refined in commit `a3a859e215d6da4d6304d4dfe8acf227599f45a4`: queue activity counts, state filters, status icons, source host/filename, timestamps, and progress wording. Validation run `49002268669` passed for that exact commit.
- Existing downloader supports sequential HTTP(S) downloads, persisted queue state, optional SHA-256 verification, retry, cancel, and export. Pause/resume and automatic game/package installation are not implemented and must not be represented as available.
- Existing touch editor already supports drag-to-move, resize, reset, and per-game persistence in the player flow. A standalone editor/preview can be considered separately.
- The source-to-ZIP packaging workflow remains manual-only. The new source changes have not yet been packaged into `PortDeck-0.4.zip`; run `.github/workflows/package-portdeck-source.yml` on this branch when archive synchronization is needed.
- Compatibility evidence model/editor and performance HUD presentation updates are committed: optional evidence fields preserve older JSON records, and the HUD displays unavailable frame/CPU/memory readings as unavailable instead of presenting zero as a measured result. Commits: `7d53d289ba02159c1fb4d08d37f8a922d1901e67`, `226fcdd93b39c428cfebb4b30b3c8e74b600d7ea`, `cea91d1e3a10d3af4ad5951c4992935d65e9460f`, `3b1f85e1f8b46209d3e2db4a2f5c235cbaa1a1d7`, and `ce30eeeb481924497e828068a78a6301f396dc94`. Validation is queued/cancelled for intermediate commits; these latest changes still need a successful source validation run and a full Xcode build.
- Save-management UI refined in commits `b0dbb85548eacbab10693a523c80da9b79ce1f33` and `9b9e80124a49a310e2d8799c8c59a09768a4c3f0`: backup storage totals, independent game filter, owner/link status, orphan indication, and overlapping-operation protection. Existing transactional restore implementation retained. Validation for this newest save-management revision is pending; no full Xcode build or device test has been performed.
- Library navigation/search presentation refined in commit `e8544f2191e3bf78b3e61b089422af2f58a7b9c5`: search now includes the saved description, result counts are visible, and an explicit no-match state offers a one-tap clear of search and filters. The latest source validation run has not yet covered this commit.
- No full PortDeck Xcode build or physical-device validation has been run for the latest product-side changes.
