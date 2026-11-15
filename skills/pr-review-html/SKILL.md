---
name: pr-review-html
description: >-
  Render a PR diff review as a self-contained HTML page inside the repo that
  groups changes by reviewer importance, separates boilerplate from core logic,
  and highlights tricky or unexpected code. Use when reviewing a pull request,
  summarizing a diff for review, or when the user asks for a PR review page,
  diff walkthrough, or change-set overview.
---

# PR Review HTML

Build one HTML page that presents a PR diff reorganized for reviewer comprehension, not in file-tree order. Adapted from Cursor's [pr-review-canvas](https://github.com/cursor/plugins/tree/main/pr-review-canvas) (MIT), with a plain HTML file in place of a Cursor Canvas so it works in any agent.

## Gather the diff

Expect a GitHub PR link (`https://github.com/<owner>/<repo>/pull/<n>`) or a number `gh` can resolve. Collect:

- `gh pr view <pr> --json number,title,url,author,baseRefName,headRefName,headRefOid,additions,deletions,body`
- `gh pr diff <pr>` for every file's path, additions, deletions, and hunks.
- `gh pr diff <pr> --name-only` for the file list the self-check uses.

**If the user didn't provide a PR, stop and ask.** Do not guess from the current branch, recent history, or a local `git diff`. If the user explicitly names a local branch or commit range instead, use `git diff <base>...<head>` and say so in the page header.

## Where the file goes

Write `<repo root>/.pr-reviews/pr-<number>.html`, overwriting an earlier review of the same PR. Make sure Git ignores it without touching the tracked `.gitignore`: add `.pr-reviews/` to `.git/info/exclude` if it is not there. Never stage or commit the page.

The page must be self-contained: inline CSS and JS, no CDN, no network fetches, so it opens offline from disk. Support light and dark with `prefers-color-scheme`.

## Header

Title, author, `base ← head`, total additions and deletions, file count, and the head SHA with the time you generated the page. The SHA tells a reader when the page is stale.

## Group changes for comprehension

Reorganize into sections ordered by reviewer value:

1. **Core logic.** New behavior, algorithm changes, state transitions, API surface changes. Show full diffs with surrounding context.
2. **Wiring & integration.** Route registration, dependency injection, config plumbing that connects the core logic. Condensed, enough to confirm correctness.
3. **Boilerplate & mechanical.** Import reordering, renames, generated code, formatting, type re-exports. A list of file names and stats inside a collapsed `<details>`. No inline diffs unless specifically relevant.

Lead with core logic. The reviewer's attention is freshest at the top. Each file appears in exactly one section; give its container a `data-file="<path>"` attribute.

## Render diffs faithfully

Diff lines come verbatim from `gh pr diff`. Never retype, paraphrase, or "clean up" code in a diff block. HTML-escape every line (`&`, `<`, `>`) before inserting it. Color added and removed lines, keep the `@@` hunk headers, and use a monospace font with horizontal scroll rather than wrapping.

## Distill complex logic into pseudocode

When a core change involves dense logic, such as deeply nested conditions, state machines, retry or backoff flows, or multi-step transformations, add a short pseudocode summary next to the diff. Strip language syntax, error handling, and boilerplate to expose the essential control flow in a few lines. Skip it for straightforward changes.

## Trace tricky logic on a concrete example

When a hunk changes behavior in a way that is hard to predict from reading it, such as reordered effects, new short-circuits, or altered edge cases, pick a small, realistic input and walk it through the old and new paths side by side. Highlight the step where they diverge and the observable outcome. Use this for genuinely surprising changes only.

## Call attention to tricky things

When a hunk contains something surprising, risky, or easy to miss, set it apart from the surrounding diff with a short tag ("Subtle", "Breaking", "Race condition", "Perf") and a one-sentence explanation. Reserve callouts for genuinely tricky items. Overuse destroys signal.

## Tone and content

Write reviewer-facing commentary, not a changelog:

- **Why** something changed, not just what changed.
- Interactions between files, for example "The new validator in `core.ts` is invoked by the route added in `routes.ts`."
- Anything the diff alone doesn't make obvious.

One or two sentences per note.

## Be creative

The sections above are a floor, not a ceiling. Ask what representation would help a reviewer understand this specific change fastest: a small inline-SVG state diagram, a before/after call graph, a table of input→output pairs, a commit timeline, a confidence note per file, or one large callout with everything else collapsed. A refactor review looks different from a bug-fix review or a new-feature review.

## Self-check

Before you hand it over:

1. Every path from `gh pr diff --name-only` appears exactly once as a `data-file` attribute. Check it with a command, not by eye:
   ```bash
   diff <(gh pr diff <pr> --name-only | sort) \
        <(grep -o 'data-file="[^"]*"' .pr-reviews/pr-<n>.html | sed 's/data-file="//; s/"$//' | sort)
   ```
2. The page has no `http` script or stylesheet references.
3. Every callout points at a real hunk on the page.

## Hand-off

If the session has an HTML preview tool, show the page there. Otherwise give the absolute file path, and `open <path>` on macOS. In chat, add only what the page does not say, such as the one or two callouts that matter most. Do not restate the page.
