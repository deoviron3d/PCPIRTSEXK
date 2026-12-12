# PortDeck

**PortDeck is an iOS game-library and runtime project.** This repository currently contains the PortDeck Xcode project archive, a browsable source mirror, and the CI workflows used to validate and build the project alongside the Madeira engine.

> **Project status:** The Madeira engine IPA build completed successfully on the integration branch. PortDeck/Madeira UI integration, device installation, signing, and physical-device game testing remain separate milestones.

## Repository layout

| Path | Purpose |
| --- | --- |
| `PortDeck-0.4.zip` | Original PortDeck project archive; retained as the build input. |
| `PortDeck/` | Extracted, browsable copy of the Xcode project, synchronized from the ZIP by GitHub Actions. |
| `.github/workflows/` | Automated archive extraction, project validation, and build workflows. |
| `docs/` | Integration notes, build status, and platform constraints. |

The ZIP remains the canonical input for the existing PortDeck build workflow. The extracted `PortDeck/` folder is a source mirror for browsing and review; do not edit it independently and expect those edits to survive the next archive synchronization. Update the source archive first, then let the extraction workflow refresh the mirror.

## Build workflows

Open **Actions** in GitHub to view workflow runs and download their artifacts.

- **Build PortDeck from ZIP** — safely checks and extracts the archive, validates the Xcode project, runs available simulator tests, builds the simulator app, and packages an unsigned iPhone IPA.
- **Build Madeira engine IPA** — checks out the pinned upstream Madeira source and recursive submodules, builds on macOS, verifies the resulting IPA archive, and uploads it as an artifact.
- **Synchronize extracted PortDeck source** — validates the ZIP and refreshes the browsable `PortDeck/` source mirror.

Artifacts are temporary GitHub Actions downloads, not committed app binaries. Check the run's **Artifacts** section; artifact retention is limited.

## Getting the source

1. Open the `PortDeck/` directory to browse the extracted Xcode project directly on GitHub.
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
- [Integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md)
