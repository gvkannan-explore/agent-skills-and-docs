# Agent instructions

Never commit or push to main, and never merge PRs. For each task: create a
branch named agent/<short-task>, commit, `git push -u origin HEAD`, then
`gh pr create --fill --draft`. Stop after opening the PR.
