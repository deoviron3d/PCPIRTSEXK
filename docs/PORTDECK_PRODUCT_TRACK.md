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

- `PortDeck-0.4.zip` is the canonical app source input.
- `PortDeck/` is a generated source mirror. Never make a mirror-only implementation change; update the canonical project archive and regenerate/verify the mirror through the repository workflow.
- Keep Madeira as a separate engine workstream. App-only SwiftUI, data-model, presentation, and management changes should use the PortDeck build/test workflow, not the expensive Madeira engine build.
- Preserve existing persistence compatibility. New Codable fields must have safe defaults so existing library JSON continues to load.
- Keep user data safe: destructive uninstall, restore, repair, and delete actions require explicit confirmation and must not silently remove saves.
- Artwork/metadata providers must be optional, cacheable, and resilient to offline use. Do not invent game compatibility claims.
- Do not add a logo or third-party assets without authorization and appropriate licensing.

## Current source inspection (feature branch)

The existing source mirror contains partial foundations, not completed product features:

- `LibraryView.swift`: basic library list, title search, add-game flow, and a management sheet; no favorites, category/filter controls, artwork cards, or richer organization were visible in the inspected implementation.
- `Models.swift`: `GameEntry` persists identity, title, runtime, bookmark, settings, dates, and handoff metadata. It does not yet contain favorite/category/artwork/metadata fields.
- `LibraryStore.swift`: JSON persistence with atomic writes, legacy-tolerant decoding, and corruption recovery.
- `ManagementView.swift`: tabbed compatibility, saves, downloads, and diagnostics management foundations.
- `TouchLayout.swift`: normalized per-game touch layout model and persistence foundation; a full visual editor still needs verification/implementation.
- `PerfMonitor.swift`: FPS, frame time, CPU, memory footprint, thermal state, and adaptive render-scale data foundation.
- `PortDeckTests.swift`: model decoding, settings, touch-layout, diagnostics-redaction, runtime preflight, and performance logic tests already exist.

These observations are source-mirror inspection only. Before app implementation, retrieve the canonical ZIP and confirm the matching files inside it. Do not mark a feature complete based on this inventory.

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

1. Confirm canonical ZIP contents and source mirror match.
2. Inspect the exact implementation and tests.
3. Make one focused change in the canonical project.
4. Regenerate/verify the source mirror.
5. Run focused tests and the PortDeck ZIP build workflow as appropriate.
6. Review the diff, test logs, and artifact; record the commit and evidence.
7. Update the master roadmap only when the relevant acceptance checks pass.

## Current status

- Track defined and source-mirror inventory inspected.
- No feature in this track is newly marked complete by this document.
- App implementation is waiting on canonical ZIP access/editing so the source-of-truth rule is preserved.
- Madeira engine build is not required for this product-side track.
