---
name: init-repo
description: Bootstrap an empty folder as a Python repo with AGENTS.md, glossary, ADRs, privacy and secret guardrails, git hooks, and CI.
disable-model-invocation: true
---

# init-repo

Turn the current folder into a new Python repository in the baseline-news24 structure. The result: `AGENTS.md` + `CLAUDE.md`, `GLOSSARY.md`, ADRs, privacy/secret/size guardrails with git hooks, one CI script, and a uv + Ruff + Pyright toolchain. `init.sh` in this folder does the work; you collect its inputs and report.

The files in `assets/` and `ml/` are a snapshot of baseline-news24 at commit `5423b4c`.

## Steps

1. **Ask** the user, in one message, for:
   - the project name (letters, digits, `.`, `_`, `-`);
   - a one-sentence description;
   - the package name, defaulting to the project name in snake_case;
   - "Will this project train models?" (yes adds the ML layer).

   Done when you have all four answers.

2. **Run** from the folder to initialize:

   ```bash
   bash <this skill's folder>/init.sh --name <name> --description "<sentence>" --package <package> [--ml]
   ```

   The script refuses a folder holding anything besides `.git/`, a README, or a LICENSE, and lists what is in the way; relay that list and stop. Otherwise it copies the assets (keeping an existing README or LICENSE), fills in the placeholders, adds the ML layer when asked, runs `git init`, `uv lock`, `uv sync --locked --group lint`, installs Gitleaks and the hooks (which set the repository identity), stages everything, and runs `bash bins/ci_tasks/perform_ci.sh`.

   Done when the script ends with `✅✅✅ CI check successfully completed` and its `Initialized` line. If a check fails, fix the cause, `git add` the fix, and rerun `bash bins/ci_tasks/perform_ci.sh` until it passes. Leave everything staged and uncommitted.

3. **Report** what was created, any kept README or LICENSE, and the next commands for the user to run themselves:

   ```bash
   git commit -m "Initialize <name>"
   gh repo create <name> --private --source . --push
   ```

   Then point out the CI document's merging section: `main` moves only by local fast-forward merges, and the `checks` status should be required in branch protection.
