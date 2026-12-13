# Third-party notices

This project contains no code copied from other repositories. Its structure was informed by
the public READMEs of these projects (design ideas only):

- Alextechgamer/bo2-ios (GPL-3.0-or-later): launcher and surface split, touch overlay with
  layout editor, hold/tap ADS, hardware controller alongside touch.
- ibuhs/NativeiOSPorts: shared HUD (FPS, CPU, RAM, thermal), Fit/Fill display modes, touch
  layout hidden when a gamepad connects.

MeloNX is referenced as an external hand-off target only; no MeloNX source or binaries are
included. Its upstream repository identifies the project as GPL-3.0:
https://github.com/AzureDominus/melonx

Cores you add later carry their own licences (for example GPL-3.0 or MIT) and must be
checked before combining them with this app.


## nxnative (external build tool, not bundled)

PortDeck includes an optional script that clones and invokes the separate
[nxnative](https://github.com/seedds/nxnative) project when the user explicitly runs it on a
compatible Mac. No nxnative source, Nintendo game data, firmware, or keys are included in this
PortDeck archive. nxnative is MIT-licensed and retains the licences of its own third-party
dependencies; consult its repository and `dm/third_party/README.md` before redistributing its
build outputs or source.
