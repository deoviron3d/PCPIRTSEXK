# PortDeck — project status

_Last reviewed: 2026-12-12_

## At a glance

**Engine progress: 25% — provisional planning estimate.** This number is a simple progress-tracking baseline, not a measured percentage of completed code or validated capability.

| Workstream | Current assessment | Evidence boundary |
|---|---|---|
| PortDeck app | Existing project and UI foundations | Audit individual features and current CI before calling them complete |
| Madeira library bridge | Partial | Metadata-only handoff, UUID mapping, and confirmed launch request are implemented in the overlay; full app/device flow remains unverified |
| Madeira runtime manager | Incomplete | Identity and observational readiness reporting are not lifecycle management |
| Graphics | Not yet device-verified | Backend presence and host checks do not prove rendering works on iPhone |
| Performance | Incomplete | No end-to-end engine performance integration is verified |
| Physical device and games | Not verified | No recorded signed installation and representative game execution |

## What exists in the integration foundation

- PortDeck metadata-only JSON export with stable PortDeck UUIDs.
- Madeira-side import and review.
- Explicit UUID associations with conflict checks.
- Madeira-side confirmation before a launch request enters Madeira's existing launch flow.
- Runtime identity and observational readiness reporting.
- Ordered overlay patches and focused host/contract tests.

See [Phase 1 Madeira status](PHASE1_MADEIRA_STATUS.md) for details and validation limitations.

## What remains before the engine foundation is complete

1. Runtime setup and installation management.
2. Dependency detection and actionable setup guidance.
3. Runtime initialization, readiness, shutdown, and failure handling connected to Madeira's actual lifecycle.
4. Supported FEX/Wine configuration.
5. Persistent per-game runtime profiles.
6. Runtime logs and diagnostics connected to real execution.
7. Validate later code changes against the patched Madeira build and current PortDeck tests; the patched IPA workflow passed at `8010d56` and PortDeck Xcode CI passed at `bd48f42`.
8. Signed installation and physical-device tests, including import, association, launch confirmation, shutdown, and representative game execution.

After Phase 1 acceptance, continue through graphics infrastructure and then performance/memory integration in the roadmap's order.

## How progress is scored

The 25% starting estimate is deliberately provisional. It is not calculated from file counts or lines of code. Increase it only when a meaningful engine capability passes its relevant acceptance checks.

Track these evidence levels separately:

- **Implemented:** code exists in the intended source/overlay.
- **Contract-tested:** focused tests pass for the relevant behavior.
- **App-built:** the actual target compiles and packages.
- **Device-verified:** the signed app runs on a physical supported iPhone.
- **Game-verified:** a named game is launched, used, and exited successfully on a recorded device/runtime/backend configuration.

A result at one level must never be described as proof of a higher level.

## Build safety

- Madeira upstream remains pinned to `fbad430410b4075192166172447c859714726de9`.
- `.github/workflows/build-madeira-engine.yml` is manually dispatched and may take hours.
- README, roadmap, status, and other documentation-only changes do not require or trigger the Madeira engine build.
- Do not merge the integration PR or reconcile divergent branches without explicit review and approval.

## Key links

- [Master feature roadmap](MASTER_FEATURE_ROADMAP.md)
- [Phase 1 Madeira status](PHASE1_MADEIRA_STATUS.md)
- [Madeira overlay](../MadeiraOverlay/README.md)
- [GitHub Actions](https://github.com/deoviron3d/PCPIRTSEXK/actions)
- [Open pull requests](https://github.com/deoviron3d/PCPIRTSEXK/pulls)
