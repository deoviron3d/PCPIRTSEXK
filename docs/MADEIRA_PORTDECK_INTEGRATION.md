# PortDeck + Madeira integration foundation

## Current implementation status

This branch establishes a reproducible, pinned Madeira engine build as the first
integration milestone. It does **not** yet merge PortDeck's SwiftUI interface
into Madeira, rename the app, or claim a completed PortDeck/Madeira product.

The existing PortDeck repository stores its project as a ZIP. The existing
PortDeck workflow builds that ZIP independently. Madeira is a full iOS app and
native runtime stack, not a drop-in framework compatible with PortDeck's
existing C runtime adapter.

## Engine source

- Upstream: https://github.com/willfaust/Madeira
- Pinned commit: `fbad430410b4075192166172447c859714726de9`
- License: GPL-3.0-or-later with Madeira Converter Exception; preserve all
  upstream notices and each dependency's license.
- Submodules must be initialized recursively. The pinned project uses
  Madeira-maintained FEX, Wine, DXMT and Madeira Dock forks.

The workflow `.github/workflows/build-madeira-engine.yml` checks out that exact
commit and its recursive submodules on macOS, runs Madeira's documented
`tools/build-ipa.sh`, verifies the IPA archive, and uploads it as a workflow
artifact. The first build is expected to take several hours and may expose
runner/toolchain or upstream build failures. A successful archive check is not
a physical-device launch test.

## Integration sequence

1. Build the pinned upstream engine without modifying its runtime.
2. Verify the IPA and test installation, JIT and Memory+ on a supported
   physical iPhone.
3. Map Madeira's actual app lifecycle, game library, rendering, input, storage,
   Steam and settings interfaces.
4. Port PortDeck features into the Madeira app in small, build-tested changes.
   Do not try to load Madeira through PortDeck's unrelated generic C ABI.
5. Rebuild and test on a physical device after each integration milestone.
6. Keep an auditable third-party notice and GPL compliance package.

## AOT status

AOT is **not implemented or enabled** in this branch. Madeira's documented
execution path uses FEX runtime translation. Any AOT experiment must be
separately designed, supported by the engine, measured against a working JIT
baseline, and reviewed for iOS executable-memory and signing constraints. Do
not expose an AOT toggle until a real, validated implementation exists.

## Platform constraints

Madeira's current README recommends iOS 26 or later for reliable operation and
requires JIT. The app cannot be assumed to run in the iOS simulator or on older
iOS versions. An unsigned/ad-hoc IPA artifact is not automatically installable;
it must be signed appropriately for the user's device and sideloading method.

## What this milestone does not claim

- No PortDeck UI merge has been completed.
- No Madeira engine has yet been built by this repository's workflow.
- No signed, installable PortDeck-branded IPA has been produced.
- No physical-device or Windows-game test has occurred.
- AOT is inactive.


## Build compatibility note

The CI build applies a narrowly scoped compatibility edit to DXMT's tessellation shader in the temporary checkout. It replaces the legacy internal Metal atomic helper with the public Metal `atomic_fetch_add_explicit` operation because the current macOS 26 runner's Metal compiler rejects the legacy helper's expanded argument list. The upstream submodule and pinned commit are not modified.
