# PR #9 integration reconciliation plan

**Status:** investigation complete; implementation porting is not yet safe to automate as a single change.

## Verified repository state (2026-12-17)

- Required working branch: `feature/native-madeira-vulkan-diagnostics`
- Required branch HEAD: `9714c367eb1c9524fea192848b7f1609631f868d`
- PR #9 head: `arena/3c24941b-pcpirtsexk` at `87b2aa208bb538b2daab0c800f5ab7362e5fb1bf`
- PR #9 is open and draft, and targets `main`.
- The branches share merge base `3f14ebfd7b1aef9e124056c6f2317087543afae2`. GitHub's compare endpoint reports the PR branch as 21 commits ahead and 190 behind the required branch (diverged).
- The PR branch introduces a substantial set of overlay patches, test harnesses, workflow files, and a modified canonical `PortDeck-0.4.zip`, as well as a mirrored `PortDeck/` tree.

This comparison is a branch-history fact, not proof that every file in the PR is safe to copy or that the PR's newer code is compatible with the current required-branch source. The compare endpoint reports many files as additions because they are not present at the shared merge base; inspect each file against the current required branch before porting it.

## Validation evidence

For the required branch HEAD `9714c367...`, the GitHub Actions pull-request event query returned:

- [Build PortDeck from ZIP, run 49038643183](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49038643183) — completed successfully.
- [Validate Madeira integration overlay, run 49038643182](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/49038643182) — completed successfully.

The overlay workflow applies patches to the pinned Madeira checkout and runs Swift frontend parsing. It is not a full Madeira Xcode build, device installation, JIT check, rendering test, or game-compatibility test.

The previously reported PR #9 runs (49054843012 and 49054838776) are historical evidence for their own head commit, not validation of the required branch HEAD or any future port.

## Safe porting order

1. Keep `feature/native-madeira-vulkan-diagnostics` as the integration target. Do not retarget or merge PR #9, and do not move either branch ref.
2. Treat `PortDeck-0.4.zip` as canonical and `PortDeck/` as a generated mirror. Never copy a mirror-only change into the target branch without tracing it to the canonical source and its packaging workflow.
3. Compare each candidate overlay patch against the current target's patch series and pinned Madeira revision. Check both application order and overlapping hunks; do not assume patch numbering implies independence.
4. Port only a single self-contained behavior with its corresponding test(s) and documentation. Preserve Madeira as the only execution host, explicit UUID mapping, and Madeira-owned launch/session lifecycle.
5. Run the overlay validator and PortDeck CI on the target branch after the port. Inspect job outcomes and logs. Do not treat syntax parsing or Foundation/WASI contract tests as iOS UI or Madeira runtime proof.
6. Only after a candidate slice has clean target-branch validation should the next dependent slice be considered.

## Immediate decision

No code from PR #9 was copied during this investigation. Its branch divergence and canonical ZIP/mirror changes require per-file source reconciliation first. The next implementation run should start by comparing the discovery-export patch and its tests against the target's current adapter contract, then port that one behavior only if it is demonstrably independent and can be validated on the target branch.

## Blockers outside source-only work

A full patched Madeira app build and real iPhone handoff/launch verification remain outstanding. Those require build/device evidence beyond the current lightweight overlay validator. Do not mark the Phase 1 library/discovery/launch lifecycle item complete until its acceptance evidence exists.
