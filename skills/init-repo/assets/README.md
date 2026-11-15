# {{PROJECT_NAME}}

{{DESCRIPTION}} Terms in this README follow the [glossary](GLOSSARY.md).

## Setup

Run this once in each clone or worktree. It installs the locked environment,
the pinned Gitleaks binary, and the git hooks, then runs the CI check:

```bash
uv sync --locked --group lint
bash scripts/install-gitleaks.sh
bash scripts/setup-hooks.sh
bash bins/ci_tasks/perform_ci.sh
```

Every module runs from the repository root with
`uv run python -m {{PACKAGE}}.<package>.<module>`.

## Guardrails and CI

Guardrails are automated checks that block a commit, a push, or a CI run.
[CI and privacy checks](docs/ci-and-privacy.md) has the full details.

- **pre-commit** checks the commit identity, scans the staged files for
  privacy findings and secrets, and blocks staged files over 20,000 bytes.
- **commit-msg** scans the message for personal information.
- **pre-push** scans the history being pushed, then runs the CI check.
- **`bins/ci_tasks/perform_ci.sh`** runs on every push and pull request in
  GitHub Actions: privacy and secret scans, the hook regression tests, Ruff
  lint and format, Pyright, the offline tests, and a syntax check of every
  shell script. A change is done when this script passes.

Commits use the owner's GitHub noreply identity
([ADR 0001](docs/adr/0001-github-noreply-identity.md)), and `main` is updated
only by fast-forward merges from a local machine; see the merging section of
the CI document.

## Repository layout

```text
{{PACKAGE}}/     project code, run with python -m
bins/ci_tasks/   the CI check; other bins/<purpose>/ folders hold hand-run scripts
scripts/         guardrail tooling and setup scripts
tests/           offline unit tests
docs/            CI document and ADRs
plans/           planning notes
```

## Tests

```bash
uv run python -m unittest discover -s tests -v
```

## Decisions

- [ADR 0001: Commits use the owner's GitHub noreply identity](docs/adr/0001-github-noreply-identity.md)
- [ADR 0002: The package is named {{PACKAGE}}, not src](docs/adr/0002-named-package.md)
- [Glossary](GLOSSARY.md)
