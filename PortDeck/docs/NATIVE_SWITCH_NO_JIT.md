# Native Switch titles without JIT

PortDeck now includes a **Native Switch (no JIT)** workflow based on the upstream
[nxnative](https://github.com/seedds/nxnative) project. This is intentionally separate from
MeloNX:

- **MeloNX** is a general-purpose Ryujinx-derived Switch emulator. Its upstream documentation
  explicitly says JIT is required and that it cannot run without JIT.
- **nxnative** is not a general-purpose emulator. It rewrites a supported title so the game's
  own ARM64 code runs on Apple silicon, supplies a Horizon-compatible host, and rebuilds Switch
  graphics on Metal. The output is a separate app for that one title, not a PortDeck plugin.

## Device and build-host requirements

Current upstream build instructions require:

- Build host: Apple-silicon Mac, macOS 26.6 or later, Xcode 27.2 or later, Homebrew, and an
  arm64 Python 3.12+ installation.
- iPhone: iOS 26 or later and A17 Pro or later.
- iPad: iPadOS 26 or later and M1 or later.

These are upstream requirements, not requirements that PortDeck can bypass. Device support and
game compatibility change upstream; consult the current nxnative README and game list before
building. An unsupported title may produce a survey/provisional build or fail to boot.

## Build a Switch 1 title

1. Back up your own game dump and keys. PortDeck does not distribute game data or keys.
2. Put the title's `.nsp`, `.xci`, `.nsz`, and/or `.xcz` files (base game plus desired updates/DLC)
   in one folder.
3. Run from the PortDeck project root on the Mac:

   ```bash
   Tools/build_native_switch_ipa.sh "$HOME/Games/MyTitle" "$HOME/keys/prod.keys"
   ```

4. The first build may take 30–60 minutes and needs approximately twice the game's data size plus
   10 GB of free disk space. The script clones nxnative into
   `~/Library/Application Support/PortDeck/nxnative` and does not modify the upstream checkout
   after cloning.
5. Install the generated IPA with a supported sideloading tool. If the installer offers an
   Increased Memory Limit option, enable it for larger titles.

## Build a Switch 2 title

Pass a supported `.nup` file or the extracted dump folder. A `.nup` input does not need `prod.keys`:

```bash
Tools/build_native_switch_ipa.sh "$HOME/Games/MyTitle.nup"
```

## PortDeck integration boundary

The resulting title app runs independently. PortDeck can keep a library entry and offer a
handoff, but cannot embed nxnative's full runtime through `GameRuntime` or its small C ABI. The
builder is a Mac-hosted workflow; it cannot run on the iPhone itself. A URL scheme is only used
for launching if the generated title app actually declares one.

## Verify current upstream instructions

- [nxnative source and current README](https://github.com/seedds/nxnative)
- [nxnative tested-game list](https://github.com/seedds/nxnative/tree/main/dm/games)
- [Community compatibility list](https://heyflorin.github.io/nx-game-list/)
- [MeloNX source and JIT requirements](https://github.com/bixinwei/melonx)

Do not treat the presence of a generated IPA as proof that a title is supported or playable. Test
the exact title on the target device and keep the upstream log when reporting failures.
