<div align="center">

# PORTDECK

### Your game library. One place to play.

**An iOS game-library and runtime project exploring a Madeira-powered path to Windows game execution.**

[![PortDeck build](https://github.com/deoviron3d/PCPIRTSEXK/actions/workflows/cloud-build.yml/badge.svg?branch=integration/madeira-engine-foundation)](https://github.com/deoviron3d/PCPIRTSEXK/actions/workflows/cloud-build.yml)
[![Madeira engine build](https://github.com/deoviron3d/PCPIRTSEXK/actions/workflows/build-madeira-engine.yml/badge.svg?branch=integration/madeira-engine-foundation)](https://github.com/deoviron3d/PCPIRTSEXK/actions/workflows/build-madeira-engine.yml)
[![Source sync](https://github.com/deoviron3d/PCPIRTSEXK/actions/workflows/extract-portdeck-source.yml/badge.svg?branch=integration/madeira-engine-foundation)](https://github.com/deoviron3d/PCPIRTSEXK/actions/workflows/extract-portdeck-source.yml)

[Explore the source](PortDeck/) · [Builds & artifacts](https://github.com/deoviron3d/PCPIRTSEXK/actions) · [Engineering roadmap](docs/ROADMAP.md) · [Master feature roadmap](docs/MASTER_FEATURE_ROADMAP.md) · [Integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md) · [Native integration plan](docs/MADEIRA_NATIVE_INTEGRATION_PLAN.md)

</div>

---

## The project

PortDeck is being developed as an iOS home for a personal game library, with a longer-term goal of bringing a capable Windows-game runtime into the experience. This branch is the engineering foundation: it preserves the original PortDeck project, makes its source browsable, and builds the Madeira engine independently while integration is planned and tested.

> **Current milestone:** the Madeira engine IPA has been built and its archive verified in GitHub Actions. This is a successful build milestone—not yet a signed, installable PortDeck release or proof of a Windows game running on an iPhone.

## At a glance

| Area | Current state |
| --- | --- |
| PortDeck project archive | Preserved in the repository |
| Browsable Xcode source | Generated from the archive |
| PortDeck CI validation | Automated |
| Madeira engine IPA | Build and archive verification passed |
| PortDeck + Madeira UI integration | Not yet completed |
| Signed device installation | Not yet verified |
| Physical-device game testing | Not yet verified |
| AOT execution | Not implemented or enabled |

## Start here

- **Browse the app:** open [`PortDeck/`](PortDeck/) to inspect the extracted Xcode project.
- **See what builds:** visit [GitHub Actions](https://github.com/deoviron3d/PCPIRTSEXK/actions) and open a workflow run’s Artifacts section.
- **Read the technical plan:** [Madeira + PortDeck integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md).
- **See verified engineering milestones:** [Engineering roadmap](docs/ROADMAP.md).
- **See the complete planned feature set and default development order:** [Master feature roadmap](docs/MASTER_FEATURE_ROADMAP.md).

## Repository layout

| Location | What it contains |
| --- | --- |
| `PortDeck-0.4.zip` | Original project archive and canonical input to the ZIP build workflow |
| [`PortDeck/`](PortDeck/) | Browsable source mirror generated from the archive |
| [`.github/workflows/`](.github/workflows/) | Build, validation, engine packaging, and source synchronization automation |
| [`docs/`](docs/) | Architecture notes, engineering milestones, master feature roadmap, and contributor guidance |

### Important: archive and source mirror

The ZIP is currently the canonical source for the existing PortDeck build workflow. The `PortDeck/` directory is regenerated from it by GitHub Actions. If app source changes, update the source archive and let the synchronization workflow refresh the mirror; editing the mirror alone will be overwritten.

## Automated builds

| Workflow | Purpose |
| --- | --- |
| [Build PortDeck from ZIP](.github/workflows/cloud-build.yml) | Safely extracts and validates the archive, runs available simulator tests, builds the simulator app, and packages an unsigned iPhone IPA |
| [Build Madeira engine IPA](.github/workflows/build-madeira-engine.yml) | Checks out the pinned Madeira source and submodules, builds on macOS, verifies the IPA archive, and uploads an artifact |
| [Synchronize PortDeck source](.github/workflows/extract-portdeck-source.yml) | Validates the ZIP and refreshes the browsable `PortDeck/` mirror |

Artifacts are downloadable from the relevant workflow run and expire according to GitHub’s retention settings. They are not permanent release downloads.

## Build locally

1. Clone the repository:
   ```bash
   git clone https://github.com/deoviron3d/PCPIRTSEXK.git
   cd PCPIRTSEXK
   ```
2. Open `PortDeck/PortDeck.xcodeproj` in Xcode after source synchronization has completed.
3. Use an Xcode version and iOS SDK compatible with the project settings. Check the [Actions workflow](.github/workflows/cloud-build.yml) for the CI environment.

The Madeira engine has its own upstream build process; see the [integration guide](docs/MADEIRA_PORTDECK_INTEGRATION.md).

## Integration principles

- Keep the upstream Madeira revision pinned and reproducible.
- Integrate against real Madeira lifecycle and runtime APIs; do not treat Madeira as a drop-in replacement for PortDeck’s unrelated generic C adapter.
- Keep changes small, reviewable, and build-tested.
- Verify signing, installation, JIT requirements, and actual gameplay on device before calling the runtime ready.
- Preserve third-party licenses and notices.

## Project status & honest boundaries

A successful CI build proves that the configured source compiled and packaged in that runner. It does not prove that the app installs, launches, performs well, or runs a game on a physical device. Madeira’s current documented execution path uses FEX runtime translation; AOT is not active in this branch. An unsigned IPA also needs appropriate signing and provisioning before installation.

For verified milestones and release constraints, see [the engineering roadmap](docs/ROADMAP.md). For the complete intended feature scope and the rule governing the next development task, see [the master feature roadmap](docs/MASTER_FEATURE_ROADMAP.md).

## Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a change. Bug reports and feature proposals can use the [GitHub Issue templates](https://github.com/deoviron3d/PCPIRTSEXK/issues/new/choose).

---

<div align="center">
**PORTDECK** · Built in the open, one verified milestone at a time.
<sub>Project identity is intentionally typographic and temporary until an official logo is ready.</sub>
</div>
