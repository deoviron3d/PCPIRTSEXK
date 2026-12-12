# iRAM+ compatibility

## What iRAM+ does

iRAM+ is a separate on-device signing/entitlement utility. It can apply the
Increased Memory Limit and Extended Virtual Addressing entitlements to an
eligible sideloaded app. It is not a game runtime, emulator, framework, or
library that PortDeck can load in-process.

PortDeck is configured to request these two entitlements in
`Config/PortDeck.entitlements`:

- `com.apple.developer.kernel.increased-memory-limit`
- `com.apple.developer.kernel.extended-virtual-addressing`

The entitlements are requests in the app's code signature. They do not grant
themselves merely because the plist exists in the source tree or inside an
unsigned IPA.

## Apply iRAM+ to PortDeck

1. Build PortDeck and install/sign it using an Apple-account-backed sideloading
   workflow. The unsigned GitHub Actions artifact is not ready to run as-is.
2. Install and open iRAM+ using the same Apple account used to sign PortDeck.
3. Select PortDeck in iRAM+ and apply Increased Memory Limit. Apply Extended
   Virtual Addressing as well if the iRAM+ version exposes it as a separate
   option.
4. Follow iRAM+'s prompts to reinstall the modified app through your sideloading
   installer. Do not keep launching an older, unmodified copy.
5. Verify the entitlements/status in iRAM+ and then launch PortDeck.

The iRAM+ publisher states that Increased Memory Limit only works for apps
signed with an Apple account, not apps installed using public enterprise
certificates. Exact UI labels and supported signing flows can change; follow
the version of iRAM+ installed on the device.

## Build/signing notes

- `project.yml` points XcodeGen at `Config/PortDeck.entitlements`.
- The repository's GitHub Actions workflow intentionally creates an unsigned
  IPA. Unsigned output does not contain an effective signed entitlement grant.
- When signing manually, preserve the two entitlement keys in the final app
  signature. If the signing tool strips or rejects them, iRAM+ cannot make an
  ineligible signature eligible by changing source code alone.
- Entitlements are not a substitute for JIT. Madeira still needs its own JIT
  enablement workflow, and memory entitlements do not make Madeira embeddable
  inside PortDeck.

## Scope

PortDeck integrates with iRAM+ operationally through a correct entitlement
file and this signing/reinstall workflow. It does not embed iRAM+'s code or
attempt to automate Apple-account authentication, signing, or installation.
