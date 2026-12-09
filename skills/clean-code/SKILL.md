---
name: clean-code
description: Apply pragmatic Clean Code principles when writing, fixing, or refactoring code, or when reviewing readability and maintainability. Use for meaningful names, cohesive functions and modules, explicit errors, strong types, and keeping complexity proportional to requirements. Require user buy-in before speculative race or security hardening. Review-only requests do not authorize edits.
---

# Clean Code

Optimize for correct behavior that the next engineer can understand and change. Treat size, duplication, and abstraction as judgment calls, not numeric targets.

## Establish the change

1. Read applicable repository instructions, the affected code and callers, and relevant tests. Preserve unrelated work.
2. Identify the requested behavior and contracts to preserve. For a refactor, include errors, side effects, ordering, and public types in those contracts.
3. Use existing research and plans; do not repeat that work for a small edit. In review-only work, report findings without editing.

## Keep responsibilities understandable

- Choose names that expose purpose, units, and domain meaning. Avoid vague utility names and obscure abbreviations.
- Keep a function focused on a coherent operation. Separate orchestration from details when that helps reading; extract a helper for a useful concept, reuse, or a complex boundary. Do not split readable code just to shorten functions.
- Keep modules cohesive and dependencies narrow. Hide implementation details behind current boundaries; do not introduce an interface for a hypothetical second implementation.
- Make mutation and I/O visible. Separate calculation from effects when practical; preserve transactional and ordering requirements.
- Consolidate repeated business rules when they must change together. Do not merge similar-looking code with different reasons to change.
- Prefer flatter control flow and clear local expressions. Avoid clever compression, arbitrary argument limits, and mandatory object-oriented patterns.
- Explain constraints and rationale in comments. Remove obsolete comments and dead code within the touched scope. Follow the formatter already in use.

## Handle errors deliberately

- Avoid `try`/`catch` where possible. Let errors reach an existing responsible boundary instead of catching at every layer.
- Retain or add a narrow catch when it performs required recovery, adds useful context with the original cause, or translates a failure into the boundary's documented response. Rethrow unrecognized failures.
- Do not silently turn failure into success, empty data, or a misleading default. Avoid catch-and-rethrow without added value, catch-and-log at every layer, and broad catch-all recovery.
- Do not replace a necessary catch with `.catch()`, unsafe prechecks, or a new result framework merely to satisfy the wording. Respect the project's established error model.
- Preserve cleanup with `finally`, context managers, or equivalent resource management. Do not remove cancellation, rollback, or release behavior during simplification.

## Keep types meaningful

- In TypeScript, avoid explicit and implicit `any`. Use inference, concrete domain types, generics that preserve relationships, and discriminated unions for distinct states.
- Treat untrusted input as `unknown`; validate at the boundary that owns it, then pass the validated type inward. Do not repeat checks on guarantees already established unless a new trust boundary or mutation invalidates them.
- Do not replace `any` with `as SomeType`, `as unknown as SomeType`, non-null assertions, or suppressed diagnostics that hide the same uncertainty.
- When a dependency forces an unsafe type, first try its exported types or a narrow adapter. If an escape hatch is unavoidable, isolate it, explain why and what was validated, and keep it out of public contracts. Respect stricter repository rules.
- Preserve compiler strictness. Do not add a validation dependency or change project-wide typing policy for a local cleanup without a concrete need.

## Gate speculative complexity

Before implementing added machinery for a speculative or vanishingly unlikely race or security edge case, explain:

1. The exact triggering sequence and resulting failure.
2. Evidence for reachability and likelihood in this system; say when likelihood is unknown instead of inventing a probability.
3. Consequences and existing protections.
4. Added state, branches, dependencies, tests, or operating burden, and the simplest alternative.

Recommend adding, deferring, or gathering evidence, then get the user's explicit buy-in before implementing that extra machinery. Cite this section as the reason for the question. Continue independent authorized work; silence is not approval. Reuse prior approval only when it covers the same change and the disclosed failure mode, likelihood, and complexity cost. An initial request to add speculative hardening is not by itself informed buy-in to tradeoffs that have not yet been explained.

Do not invoke this gate for routine in-scope correctness or baseline protections, such as required authorization, input validation, or a demonstrated concurrent update defect. Do not label an attacker-controlled path unlikely merely because no incident is recorded. If a concrete fix materially changes scope, explain the scope decision separately.

## Verify and finish

- Inspect the diff for accidental contract changes, extra abstractions, swallowed errors, unsafe types, and unrelated cleanup.
- Run the project's relevant checks. Add behavior-focused regression coverage for changed behavior or meaningful risk; do not write tests that merely mirror implementation or enforce taste.
- Use `$describe-change` for commit/PR wording. It does not authorize publishing or merging by itself.
- Report what became clearer, what behavior changed or was preserved, checks actually run, and any material unresolved issue. Stop once the requested change and relevant verification are complete.

For examples resolving ambiguous choices and source provenance, read [decisions.md](references/decisions.md). If that file doesn't exist, tell the user it is missing and ask whether to continue without it.
