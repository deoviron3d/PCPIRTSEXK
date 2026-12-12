# Implementation notes

## What is now in the app

The Library toolbar opens **Game Management**. It contains four areas:

- **Compatibility:** a local record per library game with five status levels, notes, and a runtime/core version string.
- **Saves:** snapshots the selected game file/folder into Application Support. Restore stages a copy next to the original and attempts a rollback if the swap fails.
- **Downloads:** a serial queue for user-provided HTTP(S) sources. Queue metadata is persisted, interrupted transfers return to queued state at next launch, and optional SHA-256 verification runs before a download is marked complete.
- **Diagnostics:** local event logging and a share sheet for a text export.

## Runtime launch behavior

A missing runtime ID now fails with a clear message. A runtime descriptor that is a hand-off profile also fails in the in-app player with a message directing the user to its hand-off flow. The test-pattern renderer is selected only when the library entry explicitly uses the `demo` runtime. A failed runtime start is stopped and its scoped file access is released.

Embedded framework names are restricted to letters, numbers, underscores, and hyphens, and the resolved framework path must remain inside the app's private frameworks directory.

## Data and privacy

- Compatibility, backup index, download queue, and diagnostic files are stored under the app's Application Support directory.
- Backup contents are stored locally in `SaveBackups`; backups are full file/folder snapshots and may be large.
- Downloaded files are stored locally in `Downloads`; downloads are not automatically extracted, installed, or registered as games.
- Compatibility entries are local observations, not a shared online database.
- Diagnostic export does not package game data or saves. Review the text before sharing because operating-system error strings can contain environment details.

## Verification

`Tools/validate_project.sh` checks project/entitlement syntax, shell script syntax, Swift syntax parsing, scheme XML, and key runtime-safety invariants. The `PortDeckTests` target covers backward-compatible model decoding, settings bounds, touch layout integrity, aspect ratios, compatibility status stability, and hand-off URL scheme validation.

The GitHub Actions workflow runs XCTest on an available iPhone Simulator, builds simulator and unsigned device products, and packages the IPA. A local static pass is not a substitute for those CI results or the real-device checklist in `Tests/ACCEPTANCE_CHECKLIST.md`.
