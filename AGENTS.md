# Agent instructions

Never commit or push to main, and never merge PRs. For each task: create a
branch named agent/<short-task>, commit, `git push -u origin HEAD`, then
`gh pr create --fill --draft`. Stop after opening the PR.

## Provider-agnostic skills

Every skill in this repo must run unchanged in Claude, ChatGPT, Gemini and Antigravity.

When you add or edit a skill:

1. Name the resource (title, file ID, URL, sheet tab) and the action (read, append, search, fetch) in plain words.
2. Give the fallback for when the tool is missing.
3. Keep provider tool names (such as `WebFetch`, the `Skill` tool, or a connector's function name) out of `SKILL.md`. If a skill needs one, put it in `references/<provider>.md` inside that skill's folder.
4. Leave "Derived from" credit lines as they are.
