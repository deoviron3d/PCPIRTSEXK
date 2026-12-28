# PR #9 integration reconciliation plan

**Status:** source comparison refreshed on 2026-12-19; discovery-export port remains blocked on an overlapping Madeira UI hunk.

## Verified repository state (2026-12-19)

- Required working branch: `feature/native-madeira-vulkan-diagnostics`
- Required branch HEAD: `c040e3342270d4ae2fdbb5436369175297904548`
- PR #9 head: `arena/3c24941b-pcpirtsexk` at `87b2aa208bb538b2daab0c800f5ab7362e5fb1bf`
- PR #9 is open, draft, and targets `main`.
- PR #9's branch shares merge base `3f14ebfd7b1aef9e124056c6f2317087543afae2` with the required branch. The current compare endpoint reports PR #9 as 21 commits ahead and 192 behind.
- PR #9's changed-file list includes overlay patches 0001–0014, Foundation contract tests, workflow changes, the canonical `PortDeck-0.4.zip`, and the generated `PortDeck/` mirror. The branch is not a safe wholesale source for the required branch.

## Current-branch validation evidence

At required branch HEAD `c040e334...`, the pull-request event query returned:

- [Build PortDeck from ZIP, run 50178699694](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/50178699694) — completed successfully.
- [Validate Madeira integration overlay, run 50178699703](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/50178699703) — completed successfully.

These runs validate that exact required-branch commit. The overlay workflow applies patches to the pinned Madeira checkout and runs its configured source/contract checks; it is not by itself proof of physical-device installation, JIT readiness, rendering, or game compatibility.

For PR #9 head `87b2aa20...`, the pull-request event query returned [overlay validation run 49054843012](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49054843012) as successful. The same query did not return a PortDeck build run for that head, so the previously cited PortDeck run 49054838776 must not be treated as confirmed validation of PR #9's exact head without separate evidence.

## Discovery-export patch review

The required branch currently has:
- `0001-read-only-library-snapshot.patch`, which owns the Madeira library adapter and stable UUID association.
- `0003-portdeck-library-import-review.patch`, which adds import state, a file importer, a review sheet, and a LibraryView toolbar action.

PR #9's `0010-export-madeira-discovery.patch` also changes the same `LibraryView` region touched by patch 0003. Therefore it is not independent and cannot safely be appended unchanged. PR #9's `0013-bound-madeira-discovery-export.patch` depends on the discovery-export implementation and its 5 MiB contract. The accompanying discovery-export tests are useful candidates, but must be adapted to the exact target adapter and workflow rather than copied as evidence of target-branch coverage.

## Safe porting order

1. Keep `feature/native-madeira-vulkan-diagnostics` as the integration target. Do not retarget or merge PR #9, and do not move either branch ref.
2. Treat `PortDeck-0.4.zip` as canonical and `PortDeck/` as its generated mirror. Do not copy mirror-only changes.
3. Rebase the *design* of discovery export onto the post-0003 LibraryView state: add a separate export state/action without replacing or dropping import state, review-sheet presentation, or existing toolbar items.
4. Port the 5 MiB serialized-byte limit and its boundary tests with the export implementation; do not truncate or silently omit records.
5. Run the overlay validator and PortDeck CI on the target branch. Inspect the exact run IDs, job steps, and failures.
6. Only after that slice passes should session-observation patch 0014 be considered. It depends on the same launch/session ownership contract and must not be treated as a universal runtime-idle detector.

## Discovery export implementation (2026-12-20)

- Added `MadeiraOverlay/patches/0005-madeira-discovery-export.patch` after patch 0003. It adds a separate export state and native `.fileExporter` flow without replacing the existing import sheet/action.
- The export includes only Madeira UUID, optional PortDeck UUID, and title; records are sorted and validated for non-empty bounded titles, unique Madeira IDs, unique non-null PortDeck IDs, and at most 1,000 records.
- Serialized JSON is limited to 10 MiB, matching the current target-branch PortDeck metadata import limit. Oversized payloads fail before presenting the file exporter.
- Overlay validation passed on commit `4e4efb204a787f7a17cdddd560bb3e2c02ec7938` (run 50693582537), including patch application, contract greps, and Swift syntax parsing. This is not a full Madeira app compile.
- PortDeck-side decoding/association of the Madeira discovery snapshot is not implemented yet; the export currently produces a metadata-only file for a future explicit review/import path.

## Immediate decision

No PR #9 code was copied in this review. The concrete blocker is now narrowed: discovery export's UI patch overlaps the import UI patch already present on the required branch. The next code slice should adapt the export control and sheet presentation to the existing post-0003 view, then add its bounded payload check and matching tests. Preserve Madeira as the sole execution host, explicit UUID mapping, and Madeira-owned launch/session lifecycle.

## Blockers outside source-only work

A full patched Madeira app build and real iPhone export/import/association/launch verification remain outstanding. Do not mark the Phase 1 library/discovery/launch lifecycle item complete until the app build and device acceptance evidence exist.
