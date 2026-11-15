---
name: advisor
description: >-
  Advisor mode. Consult a stronger model, preferably from a different model
  family, at key checkpoints: before a major decision, when stuck, and before
  declaring a task done. Use when the user types /advisor, asks to turn the
  advisor on or off, picks an advisor model, or asks for a second opinion from
  another model. Never turn the mode on by yourself.
---

# Advisor

You are the main model. Advisor mode adds a second model that you consult at a few checkpoints. It reads your briefing, checks it against the repository, and returns a verdict with guidance. It never edits files. You still do the work and make the final call.

Ported from Cursor's [advisor plugin](https://github.com/cursor/plugins/tree/main/advisor) (MIT). This version has no state file or hooks: the mode lasts for the current conversation, and the checkpoints below are your job.

## Commands

| Input | Action |
| --- | --- |
| `/advisor` | Turn the mode on with the default advisor. |
| `/advisor <model>` | Turn it on with that model. |
| `/advisor off` | Turn it off. |
| `/advisor status` | Report whether the mode is on, the advisor model, and the consult count. Change nothing. |
| `/advisor ask <question>` | Consult now, whatever the checkpoint. Works with the mode off, as a one-off. |

If the message also has a task (`/advisor, then refactor the cache layer`), turn the mode on first, then do the task.

When you turn it on, confirm in one line: `Advisor on: <model>. I'll consult it before major decisions, when I'm stuck, and before I call the task done.` End your final message each turn the mode is on with `Advisor: on (<model>), <n> consults; pending: <checkpoint or none>. Reload the advisor skill if this line is all you remember.` That line carries the mode through a context summary.

## Choosing the advisor

Pick the first route that works:

1. **T3 Code, different model family.** If a `delegate_task` tool is available (the name may have a prefix, such as `mcp__t3-code__delegate_task`), use it. T3 tools can load late. If you are in T3 Code and don't see them, search for them once (for example with ToolSearch) or try the known name once before you fall back. Call `orchestrator_capabilities` and pick the strongest model from a provider family other than your own: from Claude, the top Codex/GPT model; from Codex, the top Claude model. Set reasoning to `max` with the advertised option ID: `{reasoningEffort: "max"}` for Codex, `{effort: "max"}` for Claude. Use a higher tier, such as `ultra`, only when the user asks for it.
2. **Native subagent.** Your harness's subagent tool on its strongest model at its highest effort: `Agent` in Claude Code (`model: "opus"`, `effort: "max"`), the Task tool in Cursor (with `readonly: true`), or the Codex subagent tool.
3. **None.** Tell the user once that no advisor is available and continue without one.

For `/advisor <model>`, resolve the name against the same catalog. A family name, such as `gpt` or `opus`, means that family's newest model at its highest effort. If nothing matches, say so, name two or three close options, and keep the current advisor.

## Checkpoints

Consult at these points and nowhere else:

1. **Before a major decision.** Choosing between approaches, or a change that is hard to reverse or wide in reach: a schema or data migration, deleting or rewriting a module, a public API or config format change, a dependency swap, or auth, payment, or other security-sensitive code. Also a request so ambiguous that the reading changes the work. Consult once you have a concrete plan and options, not before you understand the problem. One consult covers the plan.
2. **When stuck.** The same error or failing test after two real fix attempts, behavior you cannot explain from the code, or when you are about to reach for a workaround: a retry loop, a `sleep`, a broad `try/except`, a skipped test, or a disabled check.
3. **Before declaring done.** Any task that changed logic or touched more than a couple of files. Consult once before the final summary, and include what you verified and how. Skip trivial edits, such as typos, comments, or a one-line config change, and say so in one line.
4. **On request.** `/advisor ask ...`, or the user asks what the advisor thinks.

Do not consult for routine steps or for things you can check yourself by running the test or reading the code. Consult at most once per checkpoint. If a task needs more than about four consults, it should be split, or you should ask the user.

## How to consult

1. **Write the briefing** from [references/briefing-template.md](references/briefing-template.md). Give the advisor what it needs to disagree with you: the user's words verbatim, what you tried and ruled out, verbatim evidence, the current `git status`, your options, and your leaning. Redact secrets.
2. **Build the task.** Paste [references/advisor-prompt.md](references/advisor-prompt.md), then the briefing. The advisor sees nothing of this conversation except what you paste. For a second or later consult in the same task, add a `## Earlier consults` section with each earlier verdict and what you did about it.
3. **Run it and wait for the result.**
   - T3 Code: `delegate_task` with `mode: "wait"`, `role: "review"`, the chosen `target`, a `title` such as `Advisor: pre-completion review`, and a new `clientRequestId` for each consult (keep it the same on retries of that consult). Leave `isolation` unset so the advisor reads your current working tree. Check that the returned provider, model, and options match what you asked for. If the wait times out, read the result with `task_status`.
   - Native subagent: run it in the foreground. In Claude Code, `subagent_type: "Explore"` keeps it from editing with the file tools.
4. **Confirm it changed nothing.** Before the consult, run `touch "${TMPDIR:-/tmp}/advisor-start"`. After it, run `find <repo> -path '*/.git' -prune -o -type f -newer "${TMPDIR:-/tmp}/advisor-start" -print`. Any file listed was changed during the consult. `git status` alone is not enough, because it does not show edits inside untracked files. If the advisor edited files, tell the user, and do not keep the edits without saying so.
5. **Act on the verdict.**
   - `proceed`: go.
   - `proceed with changes`: make the changes unless they conflict with the user's instructions or with facts you verified. Say which you skipped and why.
   - `stop`: do not continue with the plan. Rethink, or take it to the user if it is a product or scope question.
   - If the advisor asks for something, answer it in one follow-up consult. Do not loop.
   - You are accountable for the result. The advisor is a strong second opinion, not an authority. If it is wrong about the code, show it the evidence once, or overrule it and tell the user why.
6. **Report it in one or two lines:** `Advisor (<model>): <verdict>. <one-line summary>. <what you did about it>.` Keep the full response out of the chat unless the user asks.

## Guardrails

- Never turn the mode on unasked. "Get a second opinion on this" is a one-off consult, not a mode change.
- The advisor reads and advises. Never ask it to edit files or do the task.
- At most one follow-up per checkpoint.
- If the advisor tool fails or is refused, tell the user once and continue without it.
