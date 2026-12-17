# PortDeck project context

> Maintained source of truth for future development sessions. Update this file when architecture, source ownership, build behavior, or verified project status changes. Do not treat chat history as authoritative when it conflicts with the repository.

## Project identity

- Repository: https://github.com/deoviron3d/PCPIRTSEXK
- Active engineering branch: `integration/madeira-engine-foundation`
- Current feature branch: `feature/native-madeira-vulkan-diagnostics`
- Default branch: `main`
- Open integration pull request: https://github.com/deoviron3d/PCPIRTSEXK/pull/1
- Product: PortDeck, an iOS game-library/runtime project exploring integration with the Madeira Windows-game runtime.

## Architecture and source ownership

| Path / component | Role | Source-of-truth rule |
| --- | --- | --- |
| `PortDeck/` | Editable Xcode source tree and source of truth for app-side changes | Make focused Swift/source/resource changes here; validate before packaging. |
| `PortDeck-0.4.zip` | Synchronized project archive consumed by the ZIP build | Regenerate from `PortDeck/` using the manual `package-portdeck-source.yml` workflow; do not hand-edit the binary archive. |
| `.github/workflows/cloud-build.yml` | Safely extracts, validates, tests, builds, and packages PortDeck | Change only for a defined build requirement; preserve safety checks. |
| `.github/workflows/extract-portdeck-source.yml` | Validates ZIP and refreshes the source tree on the integration branch | Preserve path, symlink, duplicate-entry, and size checks. |
| `.github/workflows/package-portdeck-source.yml` | Packages editable `PortDeck/` into `PortDeck-0.4.zip` | Manual-only; validates source, ZIP safety/integrity, and extraction round-trip before committing the archive. |
| `.github/workflows/build-madeira-engine.yml` | Builds and verifies the Madeira engine IPA from pinned upstream source | Keep upstream revision pinned unless an explicit upgrade is planned and tested. |
| `docs/` | Architecture notes, roadmaps, and project guidance | Keep statements aligned with current repository state and verified evidence. |

### Madeira dependency

- Upstream: https://github.com/willfaust/Madeira
- Pinned commit: `fbad430410b4075192166172447c859714726de9`
- The build initializes submodules recursively.
- License: GPL-3.0-or-later with Madeira Converter Exception. Preserve upstream and dependency notices.
- Madeira is a full iOS app/runtime stack, not a drop-in framework for PortDeck's existing generic C runtime adapter.

## Verified facts and important limits

- PortDeck's ZIP extraction, source-mirror comparison, project validation, simulator tests, simulator app build, and unsigned iPhone IPA packaging have passed in GitHub Actions (see successful run [#48990250142](https://github.com/deoviron3d/PCPIRTSEXK/actions/runs/48990250142)).
- The PortDeck workflow uploads simulator and unsigned IPA artifacts. Artifacts have limited retention; check the run's Artifacts section.
- A successful build or valid IPA archive does **not** prove signing, installation, physical-device launch, or Windows-game compatibility.
- Madeira's engine IPA archive has previously passed CI packaging verification. Check the latest Actions run before stating its current status.
- PortDeck + Madeira UI integration is not complete.
- AOT is not implemented or enabled. Do not add an AOT toggle or claim AOT capability without a real implementation and tests.
- Physical-device installation, runtime/JIT requirements, and representative Windows-game execution require separate device testing.
- No project logo has been supplied. Do not invent or add one without authorization.

## Master feature roadmap and default advancement order

- **Authoritative product backlog:** [`docs/MASTER_FEATURE_ROADMAP.md`](docs/MASTER_FEATURE_ROADMAP.md).
- This master feature roadmap is separate from [`docs/ROADMAP.md`](docs/ROADMAP.md), which tracks engineering milestones and verified release readiness.
- When the user asks for general progress or an "advancement" without naming a feature, start with the first unfinished task in the first phase of `MASTER_FEATURE_ROADMAP.md` and work in listed order.
- Do not skip to a later phase because it is easier or more convenient. Break the first unfinished item into small, independently reviewable tasks.
- Only change priority when the user explicitly requests a different feature or changes the order.
- Mark roadmap work complete only after relevant implementation and acceptance evidence are verified. If blocked, document the blocker and continue with the next unblocked subtask in the same phase.
- At the time this rule was added, Phase 1 — Native Madeira foundation is the first priority.

## Build and validation workflows

Run or inspect the relevant workflow after a change:

1. **Build PortDeck from ZIP** — `.github/workflows/cloud-build.yml`; validates archive safety, confirms the generated mirror matches, runs project validation and simulator tests, builds simulator and iPhone targets, verifies packages, and uploads artifacts.
2. **Package editable PortDeck source** — `.github/workflows/package-portdeck-source.yml`; manually regenerates `PortDeck-0.4.zip` from `PortDeck/` and verifies round-trip equality.
3. **Synchronize extracted source** — `.github/workflows/extract-portdeck-source.yml`; validates ZIP and refreshes `PortDeck/` on the integration branch.
4. **Build Madeira engine IPA** — `.github/workflows/build-madeira-engine.yml`; checks out the pinned Madeira revision and recursive submodules, builds the engine, verifies the IPA archive, and uploads it.

Actions: https://github.com/deoviron3d/PCPIRTSEXK/actions

Never equate a green check on one workflow with validation of unrelated workflows or end-to-end device behavior. Inspect the specific run, jobs, steps, logs, and artifacts.

## Development protocol

Use one small, independently reviewable task at a time.

1. **Context** — identify the exact branch, relevant files, source-of-truth ownership, and current behavior.
2. **Inspect** — read the actual code, workflow, tests, and relevant logs before proposing a change.
3. **Plan** — state the root cause or intended behavior, scope, risks, and acceptance checks.
4. **Change** — make the smallest focused change; avoid unrelated refactors.
5. **Validate** — run the narrowest relevant checks, then the applicable GitHub Actions workflow.
6. **Review** — inspect the diff and complete relevant logs; verify generated artifacts when applicable.
7. **Checkpoint** — record commit, changed files, test/build evidence, limitations, and next step.

### Required safeguards

- Do not guess at code, file paths, APIs, or error causes. Inspect them first.
- Do not make broad multi-system changes in one task.
- Do not delete tests, validation, archive safety checks, or build safeguards to obtain a green check.
- Do not edit generated `PortDeck/` files as the sole source change.
- Do not change the Madeira pin or submodules silently.
- Do not claim a fix/build/test succeeded until the relevant tool or CI result confirms it.
- On failure, identify the first meaningful failing step and root cause before editing.
- Re-fetch the latest file/blob SHA before updating a file if GitHub reports a conflict.
- Keep unrelated workflows and app source untouched when working on documentation or CI-only tasks.
- Never merge pull request #1 without explicit user approval.
- The automatic repair workflow was intentionally removed. Do not recreate automatic code-repair commits or bots unless explicitly requested.

## Standard task prompt

Copy and fill in only the sections relevant to a task:

```text
Project: PortDeck iOS app; branch: feature/native-madeira-vulkan-diagnostics.
Task: [one specific change or diagnosis]
Mode: Build | Debug | Design | Refactor | Documentation
Context: [relevant file paths, current behavior, exact error/log excerpt]
Constraints: Preserve ZIP/source-mirror ownership, existing tests and safety checks; no unrelated changes.
Acceptance checks: [observable behavior and commands/workflows that must pass]
Expected output: Focused commit, validation evidence, changed-file summary, known limitations, next checkpoint.
```

## Change checkpoint template

After each meaningful task, append or summarize:

- **Task / mode:**
- **Branch and commit:**
- **Files changed:**
- **Root cause or design decision:**
- **Validation performed:**
- **Results:** passed / failed / not run (with evidence)
- **Known limitations:**
- **Next smallest task:**

## Madeira lifecycle investigation checkpoint

- Source-level lifecycle/API map: [`docs/MADEIRA_LIFECYCLE_INTEGRATION_MAP.md`](docs/MADEIRA_LIFECYCLE_INTEGRATION_MAP.md), based on pinned Madeira commit `fbad430410b4075192166172447c859714726de9`.
- Confirmed Madeira is the native execution host, not a framework implementing PortDeck's `pd_*` C ABI. PortDeck's `NativeFrameworkRuntime` must not be used to load the Madeira app.
- Mapped process/scene startup, library/session lifecycle, Wine start/finish, singleton Metal surface, input ownership, global/per-game config, storage prefix, and diagnostics.
- First Phase 1 roadmap task is complete at source-inspection level. Next task: define the minimal native PortDeck-to-Madeira integration boundary and validate it without changing the runtime launch path.
- No application source code changed in this investigation checkpoint.

## Native integration boundary checkpoint

- Boundary decision: [`docs/MADEIRA_INTEGRATION_BOUNDARY.md`](docs/MADEIRA_INTEGRATION_BOUNDARY.md).
- Madeira remains the sole native execution host and owns process startup, Wine/FEX session, Metal presentation, global input, runtime configuration, and session diagnostics.
- PortDeck contributes library identity, metadata, compatibility evidence, and user-facing management through a narrow app-layer integration service. No Madeira `pd_*` ABI, second Wine process, second render surface, or duplicate input/session manager is permitted.
- The boundary is an architecture decision only. No application source was changed and no build/device validation is implied. Next roadmap task: integrate PortDeck's game library with Madeira discovery and launch lifecycle, beginning with a read-only mapping spike.

## Related documentation

- [Master feature roadmap](docs/MASTER_FEATURE_ROADMAP.md)
- [Engineering milestone roadmap](docs/ROADMAP.md)
- [Contributing guide](../CONTRIBUTING.md)
- [Project structure](PROJECT_STRUCTURE.md)
- [Madeira integration notes](MADEIRA_PORTDECK_INTEGRATION.md)
- [Native Madeira integration plan](MADEIRA_NATIVE_INTEGRATION_PLAN.md)
- [GitHub Actions](https://github.com/deoviron3d/PCPIRTSEXK/actions)


## Madeira CI build-efficiency checkpoint

- The Madeira engine workflow supports manual dispatch and automatic validation only when `.github/workflows/build-madeira-engine.yml` itself changes on the integration branch/PR. PortDeck app/UI, library, documentation, and integration-layer commits do not automatically start the full native engine build.
- The workflow concurrency group no longer cancels an active Madeira build when a newer request arrives. GitHub allows one active and one pending run in this group; repeated manual requests can replace the pending run, but do not interrupt the active build.
- The workflow restores build products keyed by macOS version, Xcode version, pinned Madeira commit, workflow patch-set hash, and run ID. The restore prefix reuses a compatible prior cache.
- Cached paths include toolchains, selected native build intermediates, app runtime outputs, Xcode derived data, and Madeira's `.runtime-cache`.
- `MADEIRA_RUNTIME_REUSE=1` enables Madeira's upstream runtime-component cache path. Its manifests validate source/SDK keys and SHA-256 checksums before staging cached runtime files; a mismatch falls back to rebuilding that component.
- This is a safe incremental-build optimization, not a guarantee that every build will be short. First run after cache introduction is cold; cache size/eviction and upstream build-script behavior affect savings.
- No engine build was triggered by this workflow change. Validate the new cache-hit behavior on the next manually dispatched Madeira build and compare cache hit/miss plus elapsed build steps.
- Workflow change commits: `8d7ac1126ab4070a0c802f8622c188038eca2530` (cache implementation) and `79afbc7f46939ea89da1b73010592f9a4ed8ebe0` (trigger scope).


## GitHub Actions cleanup checkpoint

- The three active Actions runs were not three different build types: all three were instances of the same `Build Madeira engine IPA` workflow, triggered by two branch contexts (feature PR and integration branch).
- Set `.github/workflows/build-madeira-engine.yml` to `workflow_dispatch` only on both `feature/native-madeira-vulkan-diagnostics` and `integration/madeira-engine-foundation`. Expensive Madeira builds now require an explicit manual start.
- Set `cancel-in-progress: false` on both branches so a new run cannot terminate an active engine build.
- The feature branch retains the cache-enabled build workflow; the integration branch workflow retains its existing build recipe but no longer auto-triggers on pushes/PRs.
- The two remaining workflows have separate responsibilities: `cloud-build.yml` validates/builds/packages PortDeck from the canonical ZIP; `extract-portdeck-source.yml` synchronizes the browsable source mirror. They are not duplicate Madeira builds and were retained.
- At verification time, three already-created Madeira runs remained active/queued: `48993937915` (pending PR run), `48993435530` (running PR run), and `48990171600` (running integration push run). The available GitHub connection exposes run/job reads and reruns but no cancel-run action, so these existing runs could not be cancelled from this session. No further Madeira runs should be auto-created by ordinary source/docs/PR changes.
- Workflow commits: feature branch `76bc045f310018cbdd79cc87ba8dc6093e4c84f2`; integration branch `c8fa062225394365890fe491f13da3be43dc161e`.

## Parallel PortDeck product-side track

- User requested parallel work on library organization, downloads/installation UI, artwork/metadata, favorites/search/filters, controller layout editor, save management, performance dashboard, navigation/appearance, and compatibility reporting.
- Scope and staged acceptance criteria: [`docs/PORTDECK_PRODUCT_TRACK.md`](docs/PORTDECK_PRODUCT_TRACK.md).
- This is an app-side workstream and should not trigger Madeira engine rebuilds for UI/data-model-only changes.
- Source inspection found existing foundations in `LibraryView.swift`, `Models.swift`, `LibraryStore.swift`, `ManagementView.swift`, `TouchLayout.swift`, and `PerfMonitor.swift`; these are partial foundations, not proof that the requested features are complete.
- Editable-source workflow is now established on the feature branch: `PortDeck/` is the source of truth and `PortDeck-0.4.zip` is regenerated from it by `.github/workflows/package-portdeck-source.yml`.
- Packaging workflow commit: `14a19eed4e7a57d2b40ef3539e4b3c295b24afdc`; product-track documentation update: `79fb263f6d17c347cc58d4e69a1c576e1bb257a0`.
- The packaging workflow is manual-only and has not yet been dispatched. It validates source, ZIP safety/integrity, and extraction round-trip equality before committing the archive.
- Next: dispatch the packaging workflow once to validate the mechanism, then begin the first focused library-model/UI change directly in `PortDeck/`.
- No product feature is newly marked complete and no Madeira engine build was started for this track.
