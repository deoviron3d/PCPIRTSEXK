# Changelog

## 0.5.0 - Performance pass

- Adaptive resolution (`AdaptiveResolution`): lowers render scale under thermal pressure or Low Power Mode, and when an explicit frame-rate target is missed. Slow, hysteresis-based recovery so drawable reallocations stay rare. Per-game toggle; HUD shows the effective scale.
- Per-game frame-rate target (Auto/30/60/120). `CADisableMinimumFrameDurationOnPhone` is now set so ProMotion iPhones can exceed 60 Hz.
- Optional ABI hooks `pd_set_target_fps`, `pd_memory_warning`, `pd_thermal_state` (cores that omit them keep working). Memory warnings are logged with the footprint and forwarded to the core.
- Opaque Metal layer; guarded surface/overlay setters so SwiftUI re-applies no longer rebuild the drawable or every touch control.
- Touch-layout dragging no longer rebuilds all controls or writes UserDefaults on every touch event (saves are coalesced and flushed when editing ends).
- Perf monitor publishes one value per second, and only walks threads for CPU use while the HUD is visible.
- Demo runtime animates by real frame time and pauses its display link while paused.
- Controller sticks get a radial dead zone.
- Stale folder bookmarks are refreshed when a game launches instead of failing later.
- CI: cancels superseded runs, drops the duplicate simulator build, disables the index store.
- Madeira hand-off profile rewritten with accurate setup steps (sideload, JIT, VC++ runtime DLLs, memory expectations) and a new Porthole profile (launcher built on Madeira).
- Added tests for the new settings, adaptive resolution and dead zone. Still not compiled or run in the authoring environment; CI/Xcode must confirm.

## 0.4.0 build corrections

- Moved `URLSessionDownloadDelegate`'s download-finished callback inside `DownloadProgressDelegate`, so the delegate conforms to the required protocol.
- Removed the invalid weak capture of the SwiftUI `HandoffSheet` value from the Files-opening callback.
- Preserved the executable permission on the native Switch build helper so static validation can invoke it after ZIP extraction.


## 0.4.0 — Runtime integration foundation

- Added runtime preflight so missing, invalid, and hand-off-only runtimes are rejected before a player session is created.
- Added embedded-framework discovery and executable-path validation for native cores.
- Added optional `pd_abi_version()` validation; existing ABI v1 cores remain compatible when the function is absent.
- Improved launch diagnostics so missing embedded frameworks explain the required Xcode build-time integration.
- Documented the iOS executable-code constraint: emulator frameworks must be signed and embedded at build time; PortDeck does not download or dynamically install executable cores.


## 0.3.0 — Security and lifecycle hardening

- Redact URL credentials, query strings, and fragments before diagnostic events are written.
- Bound the active diagnostic log to approximately 2 MiB and retain one previous generation.
- Warn users to inspect diagnostic exports before sharing; arbitrary error text may still contain identifying details.
- Validate save-backup identity and derive backup paths from UUIDs, preventing a modified index from escaping the backup directory or restoring a backup onto the wrong game.
- Constrain completed-download file resolution to the app's Downloads directory and reject invalid persisted download URLs before starting a transfer.
- Prevent duplicate native runtime starts and reuse a loaded framework handle after a normal stop instead of incrementing the dynamic-loader reference count on every launch.
- Unload frameworks when ABI validation or context creation fails, and stop partially started contexts when `pd_start` reports an error.
- Add diagnostic URL-redaction regression tests and increment the app build/version to 3 / 0.3.0.

## 0.2.0 — PortDeck hardening and management foundation

- Added local compatibility records with status, notes, and runtime-version tracking.
- Added save-folder/file snapshot backups with staged restore and rollback behavior.
- Added a persisted sequential download queue with HTTP response checks, safe filenames, retries, cancellation, and optional SHA-256 verification.
- Added local diagnostic event logging and an export/share screen.
- Added a Game Management interface reachable from the library.
- Blocked unknown and hand-off-only runtimes from falling through to the demo renderer.
- Added saved-bookmark resolution errors and safer embedded-framework name/path validation.
- Fixed demo input button-state tracking so repeated press/release events cannot corrupt the held-button count.
- Added tolerant legacy `GameEntry` decoding and clamped persisted display/touch settings.
- Added touch-layout sanitization for duplicate IDs, invalid coordinates, and unsafe scales.
- Added an XCTest target, focused model/layout/scheme tests, static validation, and a device acceptance checklist.
- Updated project documentation to state exactly which services are local foundations and which external runtimes remain separate apps.

## Known validation boundary

The changes were syntax-parsed and the Xcode project/entitlement/scheme structure was statically validated in the development container. Xcode, iOS SDKs, and iOS Simulator are not installed in that environment, so no Xcode build, XCTest execution, IPA signing, or physical-device test is claimed here. CI is configured to run those Apple-platform checks.
