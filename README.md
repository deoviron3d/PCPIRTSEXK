<div align="center">

# PORTDECK

### Your game library. One place to play.

**An iOS game-library and Windows-runtime project built around a Madeira-powered execution path.**

[Project status](docs/PROJECT_STATUS.md) · [Master roadmap](docs/MASTER_FEATURE_ROADMAP.md) · [Madeira integration](docs/PHASE1_MADEIRA_STATUS.md) · [Actions](https://github.com/deoviron3d/PCPIRTSEXK/actions) · [Open work](https://github.com/deoviron3d/PCPIRTSEXK/pulls)

<sub>Built in the open. Progress measured by evidence, not promises.</sub>

</div>

---

## The vision

PortDeck aims to bring game-library management and Windows-game execution together in one polished iOS experience.

The long-term direction is a unified home for game discovery, installation, runtime configuration, graphics options, controls, compatibility information, diagnostics, and performance tools. Madeira remains the native execution host; PortDeck's integration should extend Madeira's existing lifecycle rather than create a competing runtime.

## Current snapshot

| Area | Status |
|---|---|
| PortDeck app and game-library foundations | Existing project; feature-by-feature verification ongoing |
| Madeira library handoff | Partial: metadata exchange, explicit UUID association, and confirmed launch request |
| Runtime setup and lifecycle management | Incomplete |
| Graphics backend validation | In progress in the roadmap; device capability not yet established |
| Performance and memory integration | Requires further implementation and validation |
| Physical iPhone game execution | Not yet verified |

**Engine progress: 25% — provisional planning estimate.** This is a tracking baseline, not a measured completion score. See the [project status](docs/PROJECT_STATUS.md) for the evidence rules and current blockers.

## How the integration works today

- PortDeck can export a metadata-only library snapshot.
- Madeira's integration overlay can import and review that snapshot.
- Games are associated explicitly using stable UUIDs; there is no automatic title-based matching.
- PortDeck can send a UUID-only launch request to the patched Madeira app.
- Madeira asks the user to confirm and routes an accepted request through its existing launch flow.

This is a manual, user-mediated handoff between separate apps—not live synchronization, automatic runtime management, or proof that a game launched.

## Engineering principles

- **Madeira stays the execution host.** No parallel Wine/FEX process or competing renderer is introduced by the PortDeck overlay.
- **Pinned and reproducible.** The current upstream Madeira revision is `fbad430410b4075192166172447c859714726de9`.
- **Evidence before checkmarks.** Patch application, unit tests, app compilation, IPA packaging, signed installation, device launch, and game compatibility are tracked separately.
- **DXMT is preserved.** Alternative graphics paths must be verified before being exposed as supported choices.
- **No surprise rebuilds.** The expensive Madeira IPA workflow is manual-dispatch only; documentation and presentation work must not start it.
- **No automatic code repair.** Failures are investigated and fixed deliberately.

## Repository guide

| Path | What you'll find |
|---|---|
| `PortDeck/` | Editable iOS app project |
| `PortDeck-0.4.zip` | Canonical source archive used by the existing packaging workflow |
| `MadeiraOverlay/` | Ordered, reviewable patches applied to the pinned Madeira source |
| `docs/MASTER_FEATURE_ROADMAP.md` | Ordered product backlog and live progress tracker |
| `docs/PHASE1_MADEIRA_STATUS.md` | Phase 1 implementation details, validation evidence, and device checklist |
| `.github/workflows/` | Validation, packaging, and manually dispatched engine build workflows |

## Start here

1. Read the [project status and progress tracker](docs/PROJECT_STATUS.md).
2. Review the [master feature roadmap](docs/MASTER_FEATURE_ROADMAP.md).
3. Read the [Madeira integration status](docs/PHASE1_MADEIRA_STATUS.md).
4. Browse [open pull requests](https://github.com/deoviron3d/PCPIRTSEXK/pulls) before relying on work that has not been merged.

---

<div align="center">

**PORTDECK**  
<sub>One library. A carefully integrated runtime. Verified milestones.</sub>

</div>
