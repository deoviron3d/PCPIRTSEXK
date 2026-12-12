# PortDeck roadmap

This roadmap tracks engineering milestones, not promised release dates. Items move forward only when their acceptance checks are met.

## 1. Reproducible foundation

- [x] Preserve the original PortDeck project archive.
- [x] Validate ZIP integrity and reject unsafe archive entries.
- [x] Generate a browsable source mirror from the archive.
- [x] Build and verify a Madeira engine IPA in GitHub Actions.
- [x] Document the upstream pin, license, and platform constraints.

## 2. Runtime discovery and device validation

- [ ] Confirm supported iPhone/iOS combinations against current Madeira requirements.
- [ ] Establish a supported signing and provisioning path.
- [ ] Install and launch the built Madeira app on a physical test device.
- [ ] Verify JIT and Memory+ requirements and document exact setup.
- [ ] Capture a repeatable baseline for startup, memory use, rendering, and input.

**Exit criteria:** documented physical-device launch with logs and reproducible setup steps.

## 3. PortDeck / Madeira architecture

- [ ] Map Madeira’s app lifecycle, library, rendering, input, storage, settings, and game-launch interfaces.
- [ ] Decide which PortDeck library and UI components can be retained.
- [ ] Define a narrow integration boundary based on real upstream APIs.
- [ ] Document ownership of configuration, game files, saves, and runtime state.

**Exit criteria:** agreed architecture and a minimal integration spike that builds without destabilizing either project.

## 4. Incremental feature integration

- [ ] Bring over one user-facing feature at a time.
- [ ] Add focused tests or validation for each migrated feature.
- [ ] Keep the app launchable after each integration step.
- [ ] Verify input, graphics, audio, storage, and lifecycle behavior on device.

**Exit criteria:** stable PortDeck-branded build with a tested feature set and clear known limitations.

## 5. Release readiness

- [ ] Complete signing, provisioning, and installation documentation.
- [ ] Audit all third-party licenses and notices, including Madeira and dependencies.
- [ ] Test representative games and publish a compatibility matrix based on actual results.
- [ ] Add diagnostics only with an explicit privacy design.
- [ ] Create release artifacts and user-facing installation instructions.

**Exit criteria:** reproducible release build, documented installation, tested device/game matrix, and complete notices.

## Explicit non-goals until proven

- **AOT:** not implemented or enabled in the current branch. Do not add an AOT toggle or describe it as available until built and tested.
- **Universal game compatibility:** no compatibility claims without per-game testing.
- **Signed release IPA:** current CI packaging does not itself provide a signed, installable release.

## Updating this roadmap

Check off an item only after its acceptance evidence exists in the repository or a linked workflow/device test record. Add new work under the relevant phase rather than inventing release dates.
