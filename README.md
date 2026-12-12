<div align="center">

# PORTDECK

### Your game library. One place to play.

**An iOS game-library and runtime project exploring a Madeira-powered path to Windows game execution.**

[Open the active development branch](https://github.com/deoviron3d/PCPIRTSEXK/tree/integration/madeira-engine-foundation) · [Builds & artifacts](https://github.com/deoviron3d/PCPIRTSEXK/actions) · [Roadmap](https://github.com/deoviron3d/PCPIRTSEXK/blob/integration/madeira-engine-foundation/docs/ROADMAP.md)

</div>

---

## Welcome

PortDeck is being developed as an iOS home for a personal game library, with a longer-term goal of bringing a Windows-game runtime into the experience.

Active engineering work currently lives on **[integration/madeira-engine-foundation](https://github.com/deoviron3d/PCPIRTSEXK/tree/integration/madeira-engine-foundation)**. The branch contains the original PortDeck project, a browsable source mirror, automated build workflows, and the first reproducible Madeira engine build milestone.

## Project status

- **Madeira engine build verified:** the IPA compiled and its archive was checked in [GitHub Actions run #16](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48980169872).
- PortDeck ZIP extraction and source synchronization completed successfully.
- PortDeck/Madeira UI integration is not yet complete.
- Device signing, installation, physical-device launch, and Windows-game testing are not yet verified.
- AOT is not implemented or enabled.

## Explore

- **[Browse the active source branch](https://github.com/deoviron3d/PCPIRTSEXK/tree/integration/madeira-engine-foundation)**
- **[Read the project overview](https://github.com/deoviron3d/PCPIRTSEXK/blob/integration/madeira-engine-foundation/README.md)**
- **[Follow the roadmap](https://github.com/deoviron3d/PCPIRTSEXK/blob/integration/madeira-engine-foundation/docs/ROADMAP.md)**
- **[Read the Madeira integration notes](https://github.com/deoviron3d/PCPIRTSEXK/blob/integration/madeira-engine-foundation/docs/MADEIRA_PORTDECK_INTEGRATION.md)**
- **[View Pull Request #1](https://github.com/deoviron3d/PCPIRTSEXK/pull/1)**

> A successful IPA archive build confirms CI compilation and packaging only. It does not prove that the app is signed, installable, or running on a physical iPhone. The integration branch documents these boundaries and tracks the remaining work.

---

<div align="center">
**PORTDECK** · Built in the open, one verified milestone at a time.
</div>

## Phase 1 integration on this branch

This branch carries the existing PortDeck metadata export and Madeira import/review overlay, and uses the same ordered overlay patches for validation and the Madeira IPA build. PortDeck can issue a user-confirmed UUID launch request to the patched Madeira build, but this path has not been built or device-tested and the apps remain separate. Setup/lifecycle management, FEX/Wine profiles, diagnostics, a full patched Madeira build, and physical-device testing remain outstanding. See [Phase 1 status and validation](docs/PHASE1_MADEIRA_STATUS.md).

The working branch follows the [master feature roadmap](docs/MASTER_FEATURE_ROADMAP.md), starting with the first unfinished Phase 1 item.
