# agent-skills-and-docs

Central place for agent skills, plugins, mods, and instructions, plus a place-holder for new projects.

## Skills

Skills come from two places:

- **Local skills** are real folders in `skills/`, such as `adhd`, `eli5`, `learn`, and `deslop`. These are the only skills committed here. A local skill always wins over an upstream skill with the same name.
- **Upstream skills** stay in `vendor/`, which holds gitignored clones of [pstack](https://github.com/cursor/plugins/tree/main/pstack/skills), [mattpocock/skills](https://github.com/mattpocock/skills), [html-plan](https://github.com/anthropics/claude-plugins-community), [evals-skills](https://github.com/ai-evals-course/evals-skills) by Hamel Husain and Shreya Shankar, and four research and skill-authoring skills (`source-audit`, `find-evidence`, `voice`, `skill-refiner`) from [loganthorneloe/skills](https://github.com/loganthorneloe/skills) by Logan Thorneloe. `upstream.txt` lists the sources, the commit each one is pinned to, and the skills to skip. Do not edit these clones, because a sync overwrites them.

To install or update, run `scripts/sync-skills.sh`. It checks out each upstream at its pinned commit and links every local and upstream skill into `~/.claude/skills` (Claude Code, Cursor), `~/.codex/skills` (Codex, Cursor), `~/.gemini/config/skills` (Antigravity), and `~/.gemini/skills` (Gemini CLI). It removes links to skills that are gone or skipped. Use `--dry-run` to preview it. The script is safe to rerun.

To take upstream changes, run `scripts/sync-skills.sh --check-updates`. It prints each source's pinned commit, the newest upstream commit, and a link to the diff between them. Read the diff, then edit that source's `pin` line in `upstream.txt` and sync again.

The table below predates the sync setup and lists only the original skills.

The "Cursor-specific" column is `yes` when the file has `cursor` metadata. Many of those skills also name Cursor-only tools or paths (for example `AskQuestion`, the Task tool, and `~/.cursor/rules/pstack-models.mdc`), which do not exist under Claude Code or Codex. `swarm`, `arena`, `setup-pstack`, and `poteto-mode` need the most porting.

| Skill | Cursor-specific | Description |
| --- | --- | --- |
| `adhd` | no | Parallel divergent ideation for coding agents. |
| `architect` | yes | Sketch types, signatures, and module structure before code, then stay in the loop while implementation fills in. |
| `arena` | yes | Spawn N parallel candidates at the same task, pick a base, graft the strongest parts of the losers into it. |
| `automate-me` | yes | Use for "automate me", "create/update/refresh my -mode skill", "turn/capture my preferences or working style into a skil |
| `benchmark-checklist` | yes | Vet a perf measurement (limiter, tuning, limits, errors, repeatability, relevance, and whether the work happened) before |
| `blast-radius` | yes | Find what a change could break somewhere else before it ships, beyond the diff, and prove the one fact it's safe because |
| `bro` | yes | Restate the last message in plain language with no jargon. |
| `cli-for-agents` | no | Designs or reviews CLIs so coding agents can run them reliably: non-interactive flags, layered --help with examples, std |
| `correct` | yes | Find the mistakes agents keep repeating in this repo and make each one impossible. |
| `create-learning-path` | no | Build a personalized learning roadmap with milestones and practice checkpoints |
| `create-verification-skill` | yes | Generate a project-local verification skill that drives your app the way a user does — any language, framework, or platf |
| `deslop` | no | Remove AI-generated code slop from the current branch's diff and match the surrounding style. |
| `eli5` | no | Explain a topic like I'm a 5 year old. |
| `figure-it-out` | yes | Design an auditable playbook when no narrower one fits: a large migration, an ambitious multi-part change, or work a hum |
| `how` | yes | Use for "how does X work", code walkthroughs before changing something, and placement / ownership / layering questions ( |
| `in-your-own-words` | yes | Restate in your own words what you think the user's goals are and what problem they're trying to solve. |
| `init-repo` | no | Bootstrap an empty folder as a Python repo with AGENTS.md, glossary, ADRs, privacy and secret guardrails, git hooks, and CI. |
| `interrogate` | yes | Use for "interrogate", "adversarial review", "multi-model review", "challenge this", "stress test this code", "find blin |
| `ketchup` | yes | Catch the user up on what changed in this chat since their last message, in a few plain sentences and small visuals. |
| `learn` | no | Tutor a learner through concepts, procedures, and exercises using brief diagnosis, focused scaffolds, worked examples, a |
| `maintain-verification-skill` | yes | Periodic pass that keeps a project's verification skill and feature map honest: parallel source readers per feature, one |
| `make-bot-ui` | yes | Use when building a custom UI (page, dashboard, buttons) that should wake a Grok Bot over a webhook, when the user must  |
| `no-comments` | yes | Spawn Comment Sicko, fix accepted findings, and offer encodings for claimed constraints. |
| `poteto-help` | yes | Guides users through pstack setup, /poteto-mode, and picking the skill, playbook, or principle for a task. |
| `poteto-mode` | yes | poteto's agent style for concise, detailed responses, deliberate subagents, unslopped prose, simple code, and verified w |
| `principle-attack-the-premise` | yes | Apply when two or more fixes that share one premise have failed the same gate. |
| `principle-boundary-discipline` | yes | Apply when wiring validation, error handling, or framework adapters. |
| `principle-build-the-lever` | yes | Apply to any non-trivial work, not just bulk work: edits, migrations, analyses, checks. |
| `principle-encode-lessons-in-structure` | yes | Apply when you catch yourself writing the same instruction a second time, or notice a recurring correction. |
| `principle-exhaust-the-design-space` | yes | Apply when facing a novel UI interaction or architectural decision with no precedent in the codebase. |
| `principle-experience-first` | yes | Apply when product, UX, or feature-scope tradeoffs come up. |
| `principle-explain-the-number` | yes | Apply before you trust, report, or act on a number you measured: a speedup, a regression, a throughput, a latency, or an |
| `principle-fix-root-causes` | yes | Apply when debugging. |
| `principle-foundational-thinking` | yes | Apply before writing logic: choosing core types and data structures, sequencing scaffold-vs-feature work, asking what co |
| `principle-guard-the-context-window` | yes | Apply when context is filling up: large outputs, long files, repeated reads, fan-out planning. |
| `principle-laziness-protocol` | yes | Apply when refactoring, evaluating diff size, or tempted to add abstractions, layers, or signal threading. |
| `principle-make-operations-idempotent` | yes | Apply when designing commands, lifecycle steps, or processing loops that run amid crashes, restarts, and retries. |
| `principle-migrate-callers-then-delete-legacy-apis` | yes | Apply when introducing a new internal API while old callers still exist. |
| `principle-minimize-reader-load` | yes | Apply when reviewing or shaping code that's hard to trace. |
| `principle-model-the-domain` | yes | Apply when writing stateful logic, or when code branches a lot or repeats a shape assumption across files. |
| `principle-never-block-on-the-human` | yes | Apply when tempted to ask 'should I do X?' on reversible work. |
| `principle-outcome-oriented-execution` | yes | Apply during planned rewrites and migrations with explicit phase boundaries. |
| `principle-prove-it-works` | yes | Apply after completing a task, before declaring done. |
| `principle-redesign-from-first-principles` | yes | Apply when integrating a new requirement into an existing design. |
| `principle-separate-before-serializing-shared-state` | yes | Apply when concurrent actors might write to the same file, branch, key, or state object. |
| `principle-sequence-verifiable-units` | yes | Apply to multi-step work (sweeps, migrations, runs of similar edits) and to how you stack commits and PRs. |
| `principle-subtract-before-you-add` | yes | Apply when sequencing an addition, refactor, or rewrite. |
| `principle-test-behavior-not-implementation` | yes | Apply when you write, change, or keep a test. |
| `principle-type-system-discipline` | yes | Apply when designing types, reviewing a function signature, or writing code in any statically-typed language. |
| `recall` | yes | Reconstruct your recent working context from your own chat history, live state, and the shared record (user reports, pri |
| `reflect` | yes | Spawn three parallel review subagents over the active transcript, surface learnings, and route each to a concrete edit o |
| `run-learning-retrospective` | no | Evaluate learning progress, identify blockers, and adjust the learning plan |
| `setup-pstack` | yes | Configure which models pstack uses per role and at what reasoning budget. |
| `sharpen` | yes | Sharpen a task before starting: the expert approach, what the user is really after, and the right level of specification |
| `show-me-your-work` | yes | Keep a reviewable decision trail for long-running or unattended work: a TSV log with one row per decision (what, why, ev |
| `swarm` | yes | Fan out N parallel workers, drain them, and return one report. |
| `tdd` | yes | Use only when the user explicitly asks for TDD, a failing test, or a regression test, OR when the bug has an obvious che |
| `teach` | yes | Explain a body of work plainly so a person actually understands it. |
| `technical-writing` | yes | Layered technical-writing standard: Diátaxis structure, Google developer style sentences, STE instruction rules, Global  |
| `typescript-best-practices` | yes | TypeScript best practices. |
| `unslop` | yes | Cut AI tells from any writing. |
| `why` | yes | Use for 'why does X work this way', 'why we picked Y', design rationale, regressions, postmortems, or data-backed thresh |

## Bundled `.skill` archives

The root holds one zipped skill, `html-plan.skill`. `html-plan` includes a built runtime (`htmlplan.js`, `htmlplan.css`), so its zip is the only copy of those files here.

## Installing

On this machine, each directory in the agents' skills folders is a symlink into this repository's `skills/` or `vendor/`. Edit local skills here or through the symlinks. Keep this repository at its current location, or rerun `scripts/sync-skills.sh` after moving it.

On a fresh installation, clone this repository and run `scripts/sync-skills.sh` from its root.

Keep each skill's supporting files inside its directory. Add new skills under `skills/<name>/`. Managed system skills, installed plugins, and synced application caches stay outside this repository.

Review changes with `git diff`. Moving files here makes them available to Git. It does not commit or push them.
