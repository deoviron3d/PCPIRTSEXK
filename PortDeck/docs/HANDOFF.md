# Hand-off apps

Some game runtimes are complete apps with their own renderer, input and downloader. They can't
be drawn inside PortDeck, so PortDeck hands the player over: the game stays in your library,
and the hand-off screen shows that app's steps, opens the game folder in Files, copies its path
and opens the app if you give it a URL scheme.

| Profile | Based on | Notes |
|---|---|---|
| MeloNX | MeloNX upstream README | Ryujinx-based Nintendo Switch emulator for iOS; separate app, requires JIT and Increased Memory Limit. GPL-3.0. |
| Iridium | Iridium 0.2.0 release notes and README | Needs iOS 18+, JIT and the increased-memory-limit entitlement. AGPL-3.0-only. |
| Playport | Its GitHub summary | Windows games on a stock iPhone. Check playport.dev for setup. |
| Madeira | Its GitHub README | FEX-Emu + Wine + DXMT / Metal graphics in a separate iOS app process. Requires its own JIT and memory setup. |
| Another app | You | For IPAs you build yourself (nxnative, bo2-ios, CyPort and similar). |

## MeloNX setup workflow

1. Install MeloNX from its official release channel: <https://melonx.org/> or its upstream source repository: <https://github.com/AzureDominus/melonx>.
2. Launch MeloNX and use its own file picker to import personal `prod.keys` and dumped system firmware. PortDeck does not handle, generate, or distribute these files.
3. Enable JIT using a method supported by the installed iOS version. MeloNX's upstream README says JIT is mandatory and specifically names StikDebug for iOS 26.
4. Ensure MeloNX has the required Increased Memory Limit entitlement. Its upstream README says Extended Virtual Addressing is device-dependent. These entitlements must be granted to MeloNX's own signed app; PortDeck's entitlements do not transfer to another app.
5. Import legally obtained game backups or homebrew from inside MeloNX, then launch and configure controls there. MeloNX documents support for MFi controllers and touch input.
6. Use PortDeck's MeloNX entry as a library shortcut and setup checklist. If the app exposes a URL scheme in a future release, enter that scheme in the hand-off sheet; PortDeck does not assume an undocumented scheme.

**Why not embed them**
- They are apps, not frameworks with a documented interface. For Iridium, the
  `iridium-runtime-sdk` folder looks like the integration point, but GitHub blocked automated
  access to it, so no interface was guessed.
- Wine/FEX runtimes need most of the phone's memory budget and JIT, so they can't share a
  process with another core.
- MeloNX is a full Ryujinx-derived C#/Swift app, not a documented embeddable framework. Its
  upstream code is GPL-3.0; incorporating it would require a deliberate GPL-compatible project
  licensing decision and a substantial runtime port, not just adding a framework reference.
- Linking AGPL-3.0 code would make all of PortDeck AGPL-3.0-only. Hand-off avoids that: no code
  from these apps is in PortDeck.

**iRAM+ is not a hand-off runtime:** it is a separate entitlement/signing utility. PortDeck declares the memory entitlements and documents the apply/reinstall flow in [`IRAM_PLUS.md`](IRAM_PLUS.md); it cannot embed iRAM+ or grant entitlements itself.

**URL schemes:** none are known from the public pages. Unzip the app's IPA and look in
`Payload/<App>.app/Info.plist` under `CFBundleURLTypes` → `CFBundleURLSchemes`. Without one,
"Open" shows a message and you open the app from the home screen.

**To embed a runtime instead:** paste its SDK README or headers and write a `GameRuntime`
(or export the C functions in `Runtime/portdeck_runtime.h` from a framework).


## Native Switch titles (no JIT)

PortDeck includes a separate **Native Switch (no JIT)** profile backed by nxnative. This is not
MeloNX and is not a general-purpose emulator: supported game code is rewritten for Apple silicon
and packaged as a standalone app with a Switch-compatible host and Metal graphics layer. Build
on a compatible Apple-silicon Mac with `Tools/build_native_switch_ipa.sh`; see
[`NATIVE_SWITCH_NO_JIT.md`](NATIVE_SWITCH_NO_JIT.md) for requirements, commands and limits.
The generated title app runs separately from PortDeck.
