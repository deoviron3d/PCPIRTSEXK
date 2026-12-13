# Phase 1: Madeira integration status

This branch incorporates the existing work from `feature/native-madeira-vulkan-diagnostics` at `9714c367eb1c9524fea192848b7f1609631f868d`. Madeira is pinned to `fbad430410b4075192166172447c859714726de9`. The PortDeck source tree and the ZIP used by the existing build workflow are synchronized here.

## Implemented foundation (not end-to-end verified)

- PortDeck can export its library as metadata-only version 1 JSON, including stable PortDeck UUIDs. The exporter omits game files, bookmarks, artwork references, game paths, and runtime configuration. Other user-entered descriptive text is exported verbatim and may contain sensitive information; users should review exports before sharing.
- The Madeira overlay provides discovery, explicit UUID associations, a PortDeck JSON import/review screen, and conflict-checked persistence of associations and descriptive metadata. Games must already exist in Madeira; imported names do not automatically match games. Madeira can also export a metadata-only snapshot for PortDeck; PortDeck reviews selected entries and atomically stores their Madeira identities without overwriting existing game settings. This file handoff is not live discovery.
- PortDeck can send an associated game UUID to the patched Madeira app using its existing `madeira` URL scheme. Madeira requires confirmation, resolves a unique association, and submits it to its existing `launchLibraryEntry` path. Unmodified Madeira does not implement this request. A URL open or submitted request is not proof a game started. The overlay also displays bundle/version/pin reporting and a read-only, manually refreshable JIT/signing readiness view.
- The Madeira build and overlay-validation workflows both call `MadeiraOverlay/apply.sh` so the built app receives all ordered patches, not only the first one.

Previous CI results from the development branch apply only to the commits and workflows cited in the project history; they do not verify this branch. Overlay patch application is not a full build or a runtime test.

## Still required

- Live discovery/status synchronization or a unified app. The Madeira-to-PortDeck snapshot is user-mediated and contains only IDs and titles; launch uses a user-confirmed UUID URL request. Apps remain in separate containers.
- Runtime setup/dependency management, initialization and shutdown integration, supported FEX/Wine controls, per-game profiles, and launch diagnostics connected to the actual host lifecycle. The readiness view is observational and does not implement these features.
- Extend UI/lifecycle behavior tests and validate later changes: the patched Madeira IPA workflow passed for `8010d56` and the PortDeck Xcode tests/builds and overlay contracts passed for `bd48f42`. Neither result validates subsequent code changes or device behavior.
- Signing and provisioning, installation on a physical iPhone, JIT setup, import/association and representative game launch/shutdown testing, with device, iOS and game details recorded. An unsigned IPA or simulator cannot establish device compatibility.

## Reproduce validation

On a Mac with Xcode and the required toolchains, run the repository's **Build Madeira engine IPA** workflow or follow its pinned-source and submodule setup and run the same overlay script before Madeira's build. Run the PortDeck Xcode scheme's simulator tests and device build. Review the workflow logs and IPA contents. Perform the physical-device checklist separately after proper signing and installation. Never treat a successful patch application, build, or IPA archive as proof of device gameplay.

## Local checks for this change

On the Linux workspace, the initial five patches applied in order to a clean checkout of the pinned Madeira commit; the import, launch-handler, and readiness symbols were present afterward. The script rejected an incorrect revision and a second application. The PortDeck ZIP passed integrity and source-tree comparison; plist/scheme parsing and project source-reference checks also passed. Swift/Xcode tests, the full Madeira build, and device tests were **not run** in this workspace, which has no Swift/Xcode toolchain or iPhone attached.

## Confirmed launch request (implementation, not device-verified)

1. Export the PortDeck library from the toolbar. In the PortDeck-enabled Madeira build, add the game to Madeira, import the export, review it and explicitly associate it with the existing Madeira entry.
2. In PortDeck, open that Madeira game and tap **Request launch in Madeira**. Madeira shows the matched title and requires **Play in Madeira** before entering its normal launch/JIT/session flow. An unmapped, duplicate, or currently running entry is not launched by the request.
3. Opening a URL does not confirm that this particular build received it or that a game started; custom URL schemes are not authenticated and may be claimed by another installed app. The request contains only a UUID, and Madeira requires confirmation even for links from other apps. No game paths, arguments, or credentials are passed.

The code permits reviewing and associating a subset of exported games, fixes a missing importer timestamp validator and exposes the readiness section in both settings layouts, with unknown signing status shown as unknown. CI has new executable Foundation-only tests for the actual patched URL parser, importer, and association implementation with an in-memory writer; they have not been run in this Linux workspace because Swift is unavailable. Xcode compilation and cold/warm launch, confirmation, errors, JIT and shutdown still need physical-device verification.

## Device acceptance checklist (not yet executed)

Record the exact PortDeck and patched Madeira commits, device model, iOS version, signing method, and game build for each run. Do not publish private paths, credentials, pairing files, or unreviewed logs.

- Build both apps using Xcode/CI; install appropriately signed copies on the device and confirm the overlay import and readiness UI are present. Record build logs and verify the app is not an unmodified Madeira installation.
- Add a legally obtained game in Madeira. Export PortDeck metadata, import it in Madeira, cancel once to confirm no changes, then explicitly associate the intended entries and restart Madeira to verify persistence. Test duplicate/unmapped/conflicting identities and a malformed or unsupported export.
- From PortDeck request the associated game on a cold start and while Madeira is already open. Confirm that cancellation never starts it; an unassociated UUID must not launch; confirm the selected game title before accepting.
- Exercise missing JIT/dependency and signing conditions, then configure JIT as supported by the installed build. Confirm that Madeira reports its own launch failures and no PortDeck success is inferred merely from opening the URL.
- Run a representative game, record actual initialization and graphics/input behavior, exit it using Madeira's own controls, and verify its session/restart rules and cleanup. Inspect and redact Madeira's existing logs before sharing.
- Check that an unmodified Madeira app or another app claiming the URL scheme does not produce a false launch-success report. Verify that no paths, launch arguments or credentials are in the URL.

The later local replay applied all nine current patches to the pinned checkout and passed `git diff --check`. ZIP/source synchronization and shell/plist/project-reference checks passed. A third-party Swift grammar detected no syntax errors in the modified PortDeck Swift files, Madeira launch/settings files, or the added test files; it reported one pre-existing upstream multi-trailing-closure construct in `Library.swift`. This grammar is not Swift compilation or type checking.

## Madeira-to-PortDeck discovery snapshot (not yet device-verified)

In the patched Madeira library options, choose **Export Madeira library for PortDeck**. In PortDeck tap the import icon, select the JSON, review identities and select entries to import. Existing PortDeck titles, metadata and settings are not replaced. For a game that did not already have a PortDeck association in Madeira, export the PortDeck library and explicitly associate the game in Madeira before requesting a launch. The import refuses duplicate or conflicting IDs, unsupported versions and oversized snapshots; it writes the selected changes as one atomic library snapshot. This is a manual, metadata-only handoff, not live synchronization or transfer of executables, game files, paths, bookmarks, or configuration.

The current change includes XCTest coverage for review planning, identity conflicts, persistence failures, and corrupt-library protection, and a host-side export-contract test. These tests still require Swift/Xcode; they have not run in this Linux workspace.

## Current roadmap slice: bounded PortDeck import

The first unchecked master-roadmap item remains library discovery and launch. Overlay
patch 0011 changes the Madeira file importer to read no more than 10 MiB plus one
byte before validation instead of trusting a file's reported size. It retains the
security-scoped access during the read and rejects oversized files before review.
The existing host test now exercises real files at and above the size limit and an
empty file. Overlay application and local checks are recorded separately below;
Swift tests, Xcode compilation, and device verification are still required.

Local validation for this slice: all 11 patches applied in order to a clean checkout
of `fbad430410b4075192166172447c859714726de9`; integration-symbol checks, shell
syntax, ZIP/source comparison, and `git diff --check` passed. A third-party Swift
grammar parsed the extracted importer and test sources. This was not Swift compilation:
`swiftc` and `xcodebuild` are absent, so the host boundary tests, iOS builds, and
physical-device tests were not run.

## Current roadmap slice: export validation and privacy

The version-1 PortDeck export omits artwork references (which can contain private paths or credential-bearing URLs) while retaining the JSON key as null. Before the file exporter opens, it rejects duplicate UUIDs, an empty/oversized library, fields outside Madeira's limits, and encoded payloads above 10 MiB. The local game record is unchanged. User-entered title, tags and other descriptive text are not automatically redacted. XCTest coverage has been added but requires Xcode; see the current turn's validation evidence before interpreting it as tested.

### Local host test evidence

The extracted, actual Foundation-only contracts and their test programs compiled and passed using Swift 6.4 targeting WebAssembly/WASI: PortDeck export to Madeira import (including the 10 MiB size limit, malformed metadata, duplicates, and artwork omission), Madeira's bounded file importer, Madeira launch-link validation, Madeira association logic with an in-memory writer, Madeira discovery export, and PortDeck discovery import with a minimal `GameEntry` stand-in. These tests do not compile SwiftUI, exercise the real persistent library or prove Darwin/iOS behavior. Subsequent CI evidence, including the patched Madeira IPA build at `8010d56`, is recorded below; physical-device validation remains outstanding.

## Runtime identity reporting

Madeira's readiness section now displays its own bundle identifier, marketing version, build number and the pinned upstream source revision. Empty or missing metadata is reported as unknown; build identity is not evidence of JIT readiness or compatibility. A Foundation-only Swift 6.4 WebAssembly test passed for complete, missing, blank, and malformed identity fields and the pinned revision. The SwiftUI presentation, full Xcode build and physical-device behavior remain unverified; this is not a complete runtime manager.


## Discovery export size boundary and CI evidence

Madeira now rejects an encoded discovery snapshot over PortDeck's 5 MiB import
limit before showing the exporter. The check is on encoded bytes, not just title
characters, and the UI shows an error; it does not truncate or silently omit games.
A cross-contract host test exercises an exactly-at-limit Madeira export through the
actual PortDeck decoder and verifies that one additional encoded byte is rejected.
The updated contract test passed locally on Swift 6.4 WebAssembly/WASI and in native Swift CI at `bd48f42`. The patch has not been compiled into the Madeira IPA or verified on device.

At commit `8010d56af65a7c4f3ac2f1170e3c6a4f70475c78`, [overlay validation](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49042876642)
passed native Swift parsing and all seven Foundation-only contract test steps.
[PortDeck ZIP build](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49042865237)
passed simulator XCTest, simulator build, and unsigned iPhone build for that revision.
[Patched Madeira IPA build](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49043582224)
**succeeded** for `8010d56`: the build, ZIP integrity/package checks, and IPA upload
steps passed. This build contains patches 0001–0012, not the later 0013 patch.
At `bd48f42`, [PortDeck simulator tests and unsigned builds](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49043789607)
and [native overlay contract checks](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49043789589)
passed. None of these runs covers the subsequent duplicate-local-identity change.
No physical-device testing has been performed.


## Progress tracking update — 2026-12-12

The current planning baseline for the engine is **25% (provisional estimate)**. This is not a measured percentage and does not imply that the current overlay or runtime has passed an end-to-end build/device test. The detailed feature state and evidence above remain authoritative.

Next engine acceptance work remains in Phase 1: implement and validate runtime setup/dependency handling, initialization/readiness/shutdown, supported FEX/Wine controls, per-game profiles, and diagnostics connected to Madeira's actual lifecycle. After that, continue to graphics validation and performance integration. Physical-device installation and representative game execution remain separate release gates.

The engine progress tracker is maintained in `docs/MASTER_FEATURE_ROADMAP.md`. Documentation-only tracking updates do not alter Madeira source, overlay patches, build scripts, or the pinned upstream revision.


## Duplicate local identity protection

Before preparing any Madeira discovery changes, PortDeck now rejects a local
library with duplicate PortDeck UUIDs or duplicate non-nil Madeira UUIDs, even
if the ambiguous entries are not selected. This prevents persisting an import
into an already ambiguous library; no automatic repair or deletion occurs. The
user is shown a recovery message. Foundation-only Swift/WASI tests exercised
the planner and verified unchanged memory and file contents for duplicate IDs.
The temporary WASI store harness substituted non-atomic writes because WASI
does not support Darwin's atomic write option; it only establishes that the
conflict path wrote nothing. New Xcode tests were added but not run locally.


## Observational library session state

Overlay patch 0014 shows Madeira's own library UI session state in its readiness
section, using the existing current, launching, preparing, JIT-starting and
notice fields. It distinguishes no library session, preparing, starting, an active
library session, and an action needed in Madeira. The UUID launch bridge also
rechecks these observable flags before submitting a request and refuses while
the library is starting, active, or awaiting a notice. A session being active is not
proof that Wine, a game, or graphics started, and no-session is not a universal
runtime-idle detector. The adapter neither starts nor stops Wine, tails logs, nor
returns state to the separate PortDeck app. Madeira's flags do not cover every
asynchronous preflight or external runtime activity, so this is not a complete
concurrency gate. The 32 input combinations
passed a Foundation-only Swift/WASI mapping test; Xcode compilation, actual
lifecycle transitions and device verification remain outstanding.
