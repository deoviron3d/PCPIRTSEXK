# PortDeck acceptance checklist

Run the automated static checks with `Tools/validate_project.sh`, then complete these checks on a real iOS device before release.

## Library and runtime safety
- [ ] Add, relaunch, search, play, edit settings, and remove a library entry.
- [ ] From an empty library, use the Add a game button. Confirm cancellation leaves the library unchanged.
- [ ] Attempt to remove a game, cancel the confirmation, then confirm removal; verify its game files and saves remain untouched.
- [ ] Simulate a library write failure: adding or editing stays open and reports an error, while the visible library and touch layout remain unchanged.
- [ ] Open an unreadable library fixture and confirm the unavailable state appears, adding/importing is disabled, and the original file is not overwritten.
- [ ] Confirm a missing runtime shows an actionable error and never opens the demo renderer.
- [ ] Confirm hand-off runtimes show their hand-off instructions and cannot be started as embedded cores.
- [ ] Confirm native framework load/start failures stop the partial session and release scoped file access.
- [ ] Confirm a successful runtime stops when the player view closes or the app backgrounds.

## Controller and touch input
- [ ] Connect/disconnect an Xbox and PlayStation controller.
- [ ] Verify each face, shoulder, trigger, stick, menu, options, and D-pad event.
- [ ] Verify touch controls hide only when configured and release held inputs when hidden.
- [ ] Edit, resize, reset, and relaunch to verify touch layout persistence.

## Game management
- [ ] Save and reopen compatibility status, runtime version, and notes.
- [ ] Back up a small test folder, modify a file, restore, and verify the original contents return.
- [ ] Test backup restore failure handling with an inaccessible or removed source folder.
- [ ] Queue a small HTTPS file; verify completion, retry after failure, cancel, remove, and relaunch with queued items.
- [ ] Supply a known-good and a deliberately incorrect SHA-256; verify only the matching file completes.
- [ ] Export diagnostics and inspect the file for accidental game content, credentials, signed URLs, or personal paths.
- [ ] Confirm diagnostic logs rotate after the configured size limit and the export warning is visible.
- [ ] Modify a test backup index with an invalid folder name and confirm restore/delete are rejected without touching files outside the backup root.
- [ ] Confirm a backup cannot be restored to a different library game.
- [ ] Confirm a tampered completed-download filename cannot resolve outside the Downloads folder.

## Rendering and release
- [ ] Test Metal rendering, orientation changes, Fit/Fill, aspect options, and resolution scale.
- [ ] Test HUD values and thermal-state display.
- [ ] Build Debug and Release for iOS Simulator and a physical iOS device in Xcode.
- [ ] Verify signing, entitlements, memory behavior, and installation on each supported OS/device family.


## Runtime integration 0.4.0

- [ ] Add a real iOS-native emulator framework to the app target using Embed & Sign.
- [ ] Confirm framework bundle executable is inside the framework and is arm64 device-compatible.
- [ ] Confirm `pd_create` and `pd_start` are exported; if `pd_abi_version` is exported, it returns 1.
- [ ] Confirm a missing framework is blocked by preflight with an actionable message.
- [ ] Confirm a hand-off runtime never enters the in-app Metal player.
- [ ] Run an actual game core on a physical device and verify lifecycle, resize, pause, controller input, and stop.
