---
name: describe-change
description: Draft or revise conventional commit messages, PR titles, and concise PR descriptions from the actual diff and verification evidence. Use when preparing commits or pull requests, or when a PR's scope changes. Wording requests alone do not authorize commits, pushes, PR creation, or merging.
---

# Describe Change

Describe the final change so a reviewer can understand its purpose and evidence without the conversation history.

## Inspect the evidence

1. Read repository contribution rules and PR templates. Inspect repository status and the relevant diff, including intended new files.
2. For a commit, inspect the staged diff; if nothing is staged, identify the intended changes and label the message as a draft. For a PR, establish the actual base branch and review the complete branch diff against it. Do not assume a branch name or include unrelated user changes.
3. Read actual check results. Distinguish checks that passed, failed, were omitted, or were not run. Do not infer success from scripts merely existing.

## Write the title

Use `type(scope): summary`, omitting `(scope)` when it adds no useful information. Default to these types unless an applicable project convention extends them:

| Type | Meaning |
| --- | --- |
| `feat` | New capability |
| `fix` | Correction of faulty behavior |
| `refactor` | Internal restructuring that preserves observable behavior |
| `docs` | Documentation changes |
| `test` | Test changes without product behavior changes |
| `chore` | Maintenance, tooling, or generated artifacts |

Choose the affected package or domain for the scope. Use a concise imperative summary that identifies the outcome. Prefer `fix(parser): reject incomplete records` over `fix: improvements`. Do not call a behavior change a refactor, invent an issue ID, or bury a breaking contract change. Use the repository's breaking-change notation when applicable and explain migration impact.

Apply the same convention to commit subjects and PR titles. Let a PR title describe its combined final result; it need not repeat an individual commit. For independent unrelated changes, propose separate commits rather than a vague omnibus title. Do not rearrange or stage work without authorization.

## Write the PR body

Follow an existing template. Otherwise use one or two short paragraphs plus validation when sufficient:

- Lead with the concrete problem and resulting behavior. Include a trigger and before/after example if useful.
- Explain implementation choices only when they help assess correctness or maintenance cost.
- State verification commands and observed results. Identify missing live integration evidence when mocks cover only local behavior.
- Mention compatibility, migration, or unresolved limitations only when material to this change.

Rewrite the title and body when scope changes. Remove superseded plans and conversational history. Do not claim tests passed, security improved, or performance increased without supporting evidence.

## Deliver within authorization

For a wording request, return the proposed commit subject, PR title, or body as requested. For authorized repository actions, inspect the exact changes first and perform only the requested operations. Do not create a commit, push, open a PR, or merge merely because this skill was invoked. Preserve existing work and never amend published history without authorization.

Adapted from the commit/PR convention in [OpenCode AGENTS.md](https://github.com/anomalyco/opencode/blob/dev/AGENTS.md), consulted 2026-10-23, and the user's requested format. Keep repository-specific build and branching rules local to their own projects.
