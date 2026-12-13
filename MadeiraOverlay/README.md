# Madeira integration overlay

This directory is the maintained PortDeck-side home for changes that must be applied
to the pinned Madeira application source during its build. Madeira remains the native
execution host; this overlay must not introduce a second Wine/FEX process, renderer,
input manager, or competing game catalogue.

## Upstream contract

- Repository: https://github.com/willfaust/Madeira
- Required revision: `fbad430410b4075192166172447c859714726de9`
- Apply changes only after the build workflow checks out that exact revision and
  initializes its submodules.
- Never edit the ephemeral checkout without recording the corresponding patch here.

## Patch policy

1. Keep each integration change as a small, reviewable unified diff in this directory.
2. Name patches with an ordered prefix and a short purpose, for example
   `0001-portdeck-library-read-adapter.patch`.
3. The engine workflow must verify the upstream HEAD before applying patches.
4. Apply patches with `git apply --check` before `git apply`; fail the build on
   revision mismatch or patch conflict.
5. Add source-level/host tests for mapping and duplicate-reconciliation behavior.
6. Do not add launch calls until the adapter is wired to Madeira's own
   `LibraryModel` and launch orchestration. Never call Wine entry points directly.
7. Keep PortDeck game UUIDs as external metadata identities. Store Madeira's
   authoritative entry identifier separately; do not merge on display name alone.

## First integration slice

The first code change should be a read-only library snapshot and identity mapping
inside Madeira's app target. It should expose only the minimum stable fields needed
by PortDeck (Madeira entry ID, display title, executable/profile identity when
available, and source path identity where safe). It must not mutate Madeira's
library or start a game.

Before implementing that slice, inspect the pinned upstream target membership and
actual `LibraryModel` entry type. Do not guess type names or APIs from the
architecture notes. The PortDeck standalone Xcode target cannot compile Madeira
application types, so the bridge belongs in this overlay and is compiled by the
Madeira app target.

## Current state

The first patch, `patches/0001-read-only-library-snapshot.patch`, adds a library snapshot
adapter and explicit identity association in Madeira's existing `Library.swift` compilation
unit. Each Madeira entry keeps its own UUID and may carry one optional PortDeck UUID. The
association is UUID-only, idempotent, rejects duplicate or conflicting mappings, and persists
through Madeira's own library writer. Snapshots expose both identities, title, drive_c-relative
executable path, architecture bits, and last-played date. This slice does not launch games.

The manual Madeira build workflow applies the patch only after verifying the pinned
upstream revision, using `git apply --check` first. This is a source integration slice;
it still needs an actual Madeira Xcode build and follow-up tests before it can be
considered compile-verified. No engine build has been started by adding this overlay.

## Current build path on this branch

`bash MadeiraOverlay/apply.sh /path/to/Madeira` verifies the pinned checkout and applies
all patches in filename order. Both the IPA build and overlay validation use this script.
Patches 0002–0005 add an internal launch bridge, import/review UI, and observational
readiness reporting. Patch 0006 adds a UUID-only custom-URL request from standalone PortDeck, with confirmation inside Madeira. This code has not yet been built or tested end to end on a device. See `docs/PHASE1_MADEIRA_STATUS.md` for remaining work
and build/device verification limits.

Patches 0007–0009 repair the importer timestamp validator, allow selected games to be associated while skipping other export entries, and make readiness visible in
both settings layouts, including an explicit unknown signing state. The validation
workflow now compiles Foundation-only tests extracted from the patched importer,
association code, and launch-link parser. Those tests do not replace an iOS build,
SwiftUI testing, or physical-device validation.

Patch 0010 adds a user-exported, metadata-only Madeira library snapshot for PortDeck. It does not transfer paths, game files, or settings and does not provide live discovery. Its contract and PortDeck's review/import flow still need Xcode and physical-device validation.

Patch 0012 exposes Madeira's read-only bundle/version/build identity and pinned source revision in its readiness section. Missing or blank identity fields are reported as unknown. This does not add runtime lifecycle management or certify device readiness.
