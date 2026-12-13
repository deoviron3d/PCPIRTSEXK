# PortDeck 0.4.0 validation report — Runtime integration foundation

## Checks run in the available environment

- `Tools/validate_project.sh` — passed.
- Corrected `DownloadProgressDelegate` protocol-method placement and the invalid `[weak self]` capture in `HandoffSheet`.
- `plutil -lint` on the Xcode project and entitlements — passed.
- Swift frontend syntax parsing for every Swift source and test file — passed.
- Shell syntax validation for the native Switch build script — passed.
- Native Switch build script help invocation — passed.
- XML parsing for the shared Xcode scheme — passed.
- Xcode project source-reference checks — passed.
- Standalone Swift smoke test for diagnostic URL redaction — passed.
- ZIP archive integrity — checked after packaging.

## Not run / not certified

This environment does not contain Xcode, the iOS SDK, or an iOS Simulator. Consequently:

- No iOS Simulator or device build has been completed here.
- XCTest has not been executed by Apple's test runner.
- No IPA has been signed, installed, or tested on a physical device.
- No emulator/runtime integration is claimed beyond the adapters and hand-off paths already present in the project.

Run the `PortDeck` scheme's tests and Debug/Release builds in Xcode or the included macOS GitHub Actions workflow before distributing the app. Complete `Tests/ACCEPTANCE_CHECKLIST.md` on supported devices.


## 0.4.0 runtime integration pass

- Added preflight checks before player construction for unknown, hand-off-only, and embedded native runtimes.
- Native core preflight validates a safe framework identifier, embedded framework bundle, executable location, and executable file presence.
- Added optional ABI version handshake (`pd_abi_version`, expected value 1) while preserving compatibility with earlier ABI v1 cores that omit it.
- Added tests for path traversal rejection and runtime preflight behavior.
- Added explicit documentation that executable cores must be signed and embedded at build time on iOS.

Static Swift parsing and project validation can be run with `Tools/validate_project.sh`. An Apple-hosted Xcode build and on-device runtime test are still required; no actual emulator core is bundled, so this pass implements and hardens the integration contract rather than claiming a Switch/Windows engine is now embedded.
