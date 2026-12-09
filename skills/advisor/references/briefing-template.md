# Advisor briefing

Fill every section. Quote evidence verbatim, and summarize only the narrative. Redact secrets. For a later consult in the same task, keep the headings but write only what changed since the last consult, plus the new questions, and add `## Earlier consults`.

```markdown
## Checkpoint

<major decision | stuck | pre-completion | on request>: <one line on why now>

## Repository

<absolute path of the working tree, and the branch>

## User's request

<the original request, verbatim>

<later constraints or corrections from the user, verbatim, in order>

## What has happened so far

<in order and compact: what you investigated, decided, changed, tried, and ruled out, with the reason for each>

## Evidence

<verbatim tool output for this checkpoint: errors, stack traces, test output, command output, the relevant diff hunks. Trim unrelated noise and mark each trim with [...]>

## Current state

<`git status --short` and `git diff --stat` output; files touched; anything half-done>

## Questions for the advisor

1. <specific question>
2. ...

<For a decision: the options, their tradeoffs as you see them, and your current leaning with reasons.
For stuck: what you expected, what you observed, and the hypotheses you have ruled out.
For pre-completion: what you verified and how, and what you did not verify.>

## What I need back

<for example: "a verdict and the single best next step", "confirm or refute hypothesis 2", "anything I missed before I call this done">

## Earlier consults

<later consults only: each earlier verdict, in one line, and what you did about it>
```
