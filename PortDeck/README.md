# PortDeck

PortDeck is an iOS game-library shell for native game cores and separately installed runtimes. It does not bundle commercial games, console keys/firmware, or third-party emulator engines.

## Project status

This is an evolving SwiftUI/Xcode project. The code in this archive has passed Swift syntax parsing and project-file/static validation in the supplied environment. It has **not** been built with Xcode or exercised on a physical iPhone in this environment; the release checklist in `Tests/ACCEPTANCE_CHECKLIST.md` remains mandatory.

## Included features

- Unified library with search, recently-played ordering, per-game settings, and folder/file bookmarks.
- Library removal confirmation, atomic library mutations, and error states that protect an unreadable saved library from being overwritten.
- A `GameRuntime` protocol, animated Metal test runtime, and C-ABI native-framework adapter.
- Explicit hand-off profiles for separate applications. Hand-off runtimes cannot be mistaken for embedded runtimes.
- Game controller mapping through Apple's GameController framework and configurable touch layouts.
- Metal display controls and performance HUD.
- Local per-game compatibility records (untested, playable, issues, broken) with notes and runtime version.
- Save-backup snapshots of a selected file/folder, with staged restore and rollback on swap failure.
- A persisted sequential HTTP/HTTPS download queue with retry, cancel, filename sanitization, and optional SHA-256 verification.
- Diagnostic event logging with URL credential/query redaction, bounded log rotation, and a shareable text export. Review exports before sharing because error text can still contain identifying details.
- Defensive validation of persisted backup paths and game ownership before restore/delete operations; completed download paths are constrained to the app's Downloads directory.
- An XCTest target with focused model, migration, layout, compatibility, URL-scheme, and diagnostic-redaction tests; static validation script and a device acceptance checklist.

## Important boundaries

- The download queue fetches user-supplied URLs into PortDeck's app sandbox. It is not a background transfer service, package installer, game-store integration, or copyrighted-content downloader. Queue state is persisted; an interrupted active transfer is re-queued when the app next launches. Downloads do not automatically install or register games.
- Save backups copy the entire selected file or folder. They are not emulator-specific save-state extraction and can consume substantial storage.
- Compatibility records are local user-maintained observations, not a hosted or independently verified compatibility database.
- Diagnostics are local event logs; they are not automatic crash-symbolication or remote crash reporting.
- Third-party apps such as MeloNX, Madeira, Iridium, and Playport remain separate-app hand-offs. PortDeck does not embed their engines.
- A no-JIT claim is valid only for a supported native/recompiled runtime that actually provides it. A hand-off profile does not make an emulator JIT-free.

## Build in Xcode

Open `PortDeck.xcodeproj`, select the `PortDeck` scheme, choose an iOS Simulator or physical iOS device, and build. For device installation, configure your Apple Developer Team and a unique bundle identifier under Signing & Capabilities. Entitlements only take effect when Apple grants them to the signed app; merely declaring them in an unsigned IPA does not grant them.

## Static validation and CI

Run static validation:

```sh
Tools/validate_project.sh
```

In Xcode, run the `PortDeck` scheme's tests to execute the `PortDeckTests` target. The GitHub Actions workflow runs the same static checks and XCTest on an available iPhone Simulator, then builds the Simulator and unsigned iOS device products and packages an IPA. An unsigned IPA is not install-ready; it must be signed through a legitimate Apple provisioning workflow. CI build success does not replace on-device runtime testing.

## Native Switch workflow

`Tools/build_native_switch_ipa.sh` is a separate per-title build workflow for supported titles using upstream nxnative. It is not a universal Switch emulator, does not build on the phone, and does not remove compatibility or legal requirements. See `docs/NATIVE_SWITCH_NO_JIT.md`.

## Licensing

Review `THIRD-PARTY-NOTICES.md` and choose/add the project's own license before redistribution. Do not assume that the presence of a runtime adapter grants permission to redistribute an upstream emulator or game core.


## Native runtime integration (0.4.0)

PortDeck supports two real execution models: (1) an embedded native core implementing the PortDeck C ABI, and (2) a separately installed app opened through a user-configured URL scheme or hand-off instructions. DemoRuntime is explicitly a test renderer, not an emulator.

For embedded cores, add the signed `.framework` to the Xcode project and the app target's **Frameworks, Libraries, and Embedded Content** with **Embed & Sign**. Its framework bundle executable must be named by its `CFBundleExecutable` metadata and export `pd_create` and `pd_start`. The optional `pd_abi_version` must return `1` when present. PortDeck validates the embedded bundle before entering the player and validates ABI symbols before starting a game.

**Important platform boundary:** iOS does not allow PortDeck to fetch arbitrary executable emulator cores and load them after installation. A core must be built for iOS, signed, and embedded at app build time. Actual emulator engines (for example, a Switch or Windows compatibility core) are not included in this repository; their upstream source, licenses, platform support, and integration work must be assessed separately.


### Library filtering and ordering

The library uses the shared `GameLibraryQuery` helper for favorite/category filters,
metadata search (including runtime IDs and tags), and stable activity ordering.
Its behavior is covered by unit tests so the library list and future library surfaces
can share the same filtering rules.
