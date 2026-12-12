# PortDeck

**PortDeck is an iOS game-library and runtime project.** This repository contains the PortDeck Xcode project archive, a browsable source mirror, and the CI workflows used to validate and build the project alongside the Madeira engine.

<details>
<summary><strong>Current status</strong></summary>

- <strong>Madeira engine build:</strong> successful — [GitHub Actions run #16](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48980169872).
- <strong>PortDeck ZIP extraction:</strong> successful — [source synchronization run](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48990123143).
- PortDeck/Madeira UI integration, IPA signing, device installation, and physical-device game testing remain separate milestones.

</details>

## Repository layout

| Path | Purpose |
| --- | --- |
| `PortDeck-0.4.zip` | Original PortDeck project archive; retained as the build input. |
| [`PortDeck/`](PortDeck/) | Extracted, browsable copy of the Xcode project, synchronized from the ZIP by GitHub Actions. |
| `.github/workflows/` | Automated archive extraction, project validation, and build workflows. |
| [`docs/`](docs/) | Integration notes, build status, and platform constraints. |

The ZIP remains the canonical input for the existing PortDeck build workflow. The extracted `PortDeck/` folder is a source mirror for browsing and review; do not edit it independently and expect those edits to survive the next archive synchronization. Update the source archive first, then let the extraction workflow refresh the mirror.

## Build workflows

Open **[Actions](https://github.com/deoviron3d/PCPIRTSEXK/actions)** in GitHub to view workflow runs and download their artifacts.

- **Build PortDeck from ZIP** — safely checks and extracts the archive, validates the Xcode project, runs available simulator tests, builds the simulator app, and packages an unsigned iPhone IPA. The workflow definition is in `.github/workflows/cloud-build.yml`.
- **Build Madeira engine IPA** — checks out the pinned upstream Madeira source and recursive submodules, builds on macOS, verifies the resulting IPA archive, and uploads it as an artifact. The latest successful run is [#16](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48980169872).
- **Synchronize extracted PortDeck source** — validates the ZIP and refreshes the browsable `PortDeck/` source mirror. The latest successful extraction is [here](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48990123143).

Artifacts are temporary GitHub Actions downloads, not committed app binaries. Download the Madeira artifact from run #16's **Artifacts** section. GitHub expires artifacts after the configured retention period.

## Getting the source

1. Open the [`PortDeck/` directory](PortDeck/) to browse the extracted Xcode project directly on GitHub.
2. To work locally, use **Code → Download ZIP** for the repository, or clone it:
   ```bash
   git clone https://github.com/deoviron3d/PCPIRTSEXK.git
   cd PCPIRTSEXK
   ```
3. Open `PortDeck/PortDeck.xcodeproj` in Xcode after the extraction workflow has completed.

## Current integration boundaries

- Madeira is built from the pinned upstream revision documented in [the integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md).
- A successful IPA archive build is not proof of successful installation or launch on a physical iPhone.
- An unsigned IPA is not automatically installable; signing and device provisioning are still required.
- AOT is not implemented or enabled in the current integration branch. The current execution path relies on FEX runtime translation.

## Contributing and troubleshooting

- Keep `PortDeck-0.4.zip` valid and preserve its single Xcode project layout.
- Review the corresponding GitHub Actions run before treating a change as build-verified.
- Do not remove archive validation, project validation, or test steps to make a workflow pass.
- See [Madeira / PortDeck integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md) for the pinned source, licensing, platform requirements, and staged integration plan.

## Links

- [Repository](https://github.com/deoviron3d/PCPIRTSEXK)
- [Actions and build artifacts](https://github.com/deoviron3d/PCPIRTSEXK/actions)
- [Successful Madeira IPA build](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48980169872)
- [Integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md)
