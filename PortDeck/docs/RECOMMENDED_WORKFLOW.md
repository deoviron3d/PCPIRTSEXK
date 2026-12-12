# Recommended PortDeck workflow

## Nintendo Switch titles: choose the runtime deliberately

### Native per-title build (no JIT)

- Prefer **Native Switch (no JIT)** when the exact title is supported by nxnative and the device
  meets its current requirements.
- Build on an Apple-silicon Mac with `Tools/build_native_switch_ipa.sh`; see
  [`NATIVE_SWITCH_NO_JIT.md`](NATIVE_SWITCH_NO_JIT.md).
- Each build is a standalone app for one title. PortDeck tracks the entry and hands off; it does
  not embed the nxnative runtime.

### MeloNX emulator (JIT required)

- Use **MeloNX (Switch)** when you need its general-purpose emulator workflow and can satisfy
  its current JIT and memory requirements.
- Import personal keys, firmware, and game backups through MeloNX's own file picker.
- MeloNX's upstream documentation says it cannot run games without JIT. Do not describe MeloNX
  as a no-JIT runtime; use nxnative for supported native per-title builds instead.

## Windows titles

- Use Madeira, Iridium, or Playport only when that app supports the target game and device.
- Keep each emulator in its own process. PortDeck's in-process runtime ABI is intended for
  lightweight native cores that explicitly implement `Runtime/portdeck_runtime.h`.

## Native PortDeck cores

- Implement `GameRuntime` only for a core designed to be embedded in an iOS app process.
- Keep large runtimes isolated; do not attempt to load an entire standalone emulator through
  the dynamic framework ABI.
- Add the core's licence and notices before distributing a combined binary.

## Build and quality gate

- Open the checked-in `PortDeck.xcodeproj` and build the shared `PortDeck` scheme.
- GitHub Actions builds both iOS Simulator and unsigned iOS device configurations.
- A successful unsigned build does not grant private Apple entitlements or make JIT available.
- Test on a physical device after signing; verify document-picker access, gamepad connect/disconnect,
  app backgrounding, memory pressure, and shutdown/relaunch behavior.
