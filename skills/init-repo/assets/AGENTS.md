# Agent instructions

## Git

- Stage finished changes with `git add`, but do not commit unless the user asks for a commit at that moment. A plan that lists commits is not that request.
- Do not push. The user pushes.

## Project

- Use the terms in GLOSSARY.md.
- Record each decision that is hard to reverse, surprising without context, and the result of a real trade-off as an ADR in `docs/adr/`.
- A change is done when `bash bins/ci_tasks/perform_ci.sh` passes.

## Layout

- `scripts/` holds tooling that sits outside the package: CI checks, git hooks, and setup scripts.
- `bins/` holds the shell entry points, one folder per purpose, such as `data/` or `train/`. `ci_tasks/` holds only what CI runs. Scripts you run by hand never go in `ci_tasks/`.
- Code that is part of the project workflow lives in `{{PACKAGE}}/` and runs from the repository root with `uv run python -m {{PACKAGE}}.<package>.<module>`.
- Workflow stages talk to each other only through files on disk, so each one can be rerun, tested, and inspected alone.
- `plans/` holds planning notes.

## Code

- Inline logic used once; extract a function when it has a second caller or is independently testable.
- Let exceptions propagate. Catch only a specific exception you can handle at that point.
- Type everything precisely; use `typing.Any` only where a library forces it.
- Validate unknown values once, at the boundary that owns them, then pass typed values inward. Trust guarantees from schemas, constructors, and types without rechecking them.
- Build the simplest design that fully meets current requirements and will last: no speculative abstractions or configuration, and no stopgaps meant to be replaced.
    - Before adding complexity for an unlikely race or security edge case, explain the failure mode, likelihood, and complexity cost to the user and get their buy-in.
- Grow the system in layers: start from the smallest version that works end to end, and add each capability on top of a working product.
- Prefer established, well-maintained libraries over reimplementing common functionality.
- When printing to the terminal, use rich.print or logging.info whenever appropriate.
