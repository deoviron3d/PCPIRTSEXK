# Contributing to PortDeck

Thanks for helping improve PortDeck. The project is actively being integrated, so correctness and clear build evidence matter more than the size of a change.

## Before changing code

1. Read the [project roadmap](docs/ROADMAP.md) and [Madeira integration notes](docs/MADEIRA_PORTDECK_INTEGRATION.md).
2. Check open [pull requests](https://github.com/deoviron3d/PCPIRTSEXK/pulls) and current [Actions runs](https://github.com/deoviron3d/PCPIRTSEXK/actions).
3. Identify whether a file is source-of-truth or generated output before editing it.

## Source-of-truth rules

- `PortDeck-0.4.zip` is the canonical input for the existing PortDeck build workflow.
- `PortDeck/` is a generated mirror. Do not make a source change only there; update the archive and run source synchronization.
- Keep the pinned Madeira revision and submodules reproducible. Do not silently move the pin.
- Do not remove validation, archive-safety checks, or tests simply to get a green workflow.

## Change process

1. Keep each change focused and explain why it is needed.
2. Preserve existing behavior unless the change explicitly intends to alter it.
3. Run the relevant validation/build workflow.
4. Review the complete Actions log and generated artifact—not just the green check mark.
5. Update documentation when behavior, requirements, or project status changes.

## Pull request checklist

- [ ] The change has a clear purpose and concise description.
- [ ] Generated files and source-of-truth files are handled correctly.
- [ ] No unrelated files or build safeguards were removed.
- [ ] Relevant tests or GitHub Actions workflows were run.
- [ ] Build claims distinguish simulator, IPA archive, signed install, and device test.
- [ ] Third-party license notices are preserved where applicable.

## Reporting a problem

Use the [bug report template](.github/ISSUE_TEMPLATE/bug_report.md). Include the workflow run URL, failing job/step, and relevant log excerpt for build issues. Never include signing certificates, provisioning secrets, access tokens, or private keys.

## Scope and expectations

A successful archive build is not the same as a verified physical-device release. Describe exactly what was tested and avoid claims of device compatibility or game support without reproducible evidence.
