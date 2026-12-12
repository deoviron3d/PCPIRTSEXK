# PortDeck cloud coding agent

The scheduled cloud coding workflow is `.github/workflows/portdeck-cloud-agent.yml`.

## One-time setup required

The workflow uses the Gemini CLI and expects a repository Actions secret named `GEMINI_API_KEY`.

1. Create a Gemini API key in Google AI Studio: https://aistudio.google.com/app/apikey
2. In GitHub, open this repository's **Settings → Secrets and variables → Actions**.
3. Choose **New repository secret**.
4. Set the name to `GEMINI_API_KEY` and paste the key as its value.
5. Open **Actions → PortDeck cloud coding agent → Run workflow** to start the first run.

Use a provider key with an appropriate free quota. Google may change free-tier availability, rate limits, model access, and terms; this workflow does not guarantee unlimited free inference. GitHub Actions minutes and repository limits also apply. Do not add a paid billing method unless you explicitly choose to.

## What each run does

- Runs on GitHub-hosted Ubuntu, once daily at 23:30 UTC, or manually.
- Reads the master roadmap and selects one small slice from the first unfinished Phase 1 item.
- Uses a dedicated automation branch based on `feature/native-madeira-vulkan-diagnostics`.
- Runs narrow checks, checks the diff, and opens a **draft pull request** when it has changes.
- Does not merge pull requests or publish releases.

The agent is deliberately not given the GitHub write token in its model-execution step. The token is supplied only afterward to publish the branch and draft PR. The workflow refuses changes to GitHub workflow files and obvious signing/provisioning paths. Review every generated diff and CI result before merging.

## Important limitations

- This is scheduled automation, not a continuously running computer. It runs once per day and has a 30-minute job limit.
- The free model quota and GitHub Actions allowance can be exhausted or changed by their providers.
- The Ubuntu runner cannot perform a full Xcode/iOS build or physical-device test. Existing macOS workflows remain separate.
- A failed run, missing API key, quota limit, or unsupported task requires investigation; no successful implementation is assumed until its PR checks pass.
