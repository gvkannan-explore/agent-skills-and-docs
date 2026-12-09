# Antigravity delivery and UI notes for `html-questions`

Read this only when running in Antigravity.

## Delivery

- Load and follow the `generative_ui` skill for Antigravity theming and artifact delivery.
- Save the page in the conversation's artifact directory (for example `<artifact_dir>/questions_<slug>.html` or `<artifact_dir>/questions.html`) using `write_file` with `ArtifactMetadata`: `UserFacing: true`, `RequestFeedback: false`.
- Deliver it as a **standalone side-pane artifact** (do not use `<agent-embed>`); link to it in chat and tell the user to fill it out in the side pane and paste the copied answer block back.
- Keep `ask_question` for single-step workflow gates (such as the Coverage Gate in `job-apply`); use `html-questions` for batched open questions (or carried-over confirmations).

## Styling and interactivity

- Use Antigravity's semantic CSS variables (`--background`, `--card`, `--foreground`, `--muted-foreground`, `--border`, `--primary`) so the form renders cleanly in both light and dark themes.
- If using Tailwind CSS, load only `https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js` (no other external CDN links).
- Include:
  - A compact header with context and a live reviewed counter (`0 / N reviewed`).
  - Per-question untouched tracking: mark a question reviewed when the user clicks an option or types into its note field, and tag untouched fact questions `(default, not reviewed)` in the copied output.
  - A **Carried over** section (only when prior confirmed facts exist) with one compact row per fact, its date, a `Keep` checkbox checked by default, and an optional edit input.
  - A sticky bottom bar with **Copy Answers** (`navigator.clipboard.writeText(...)`) plus a visible or toggleable fallback `<textarea>` so the user can always copy the output even if clipboard permissions are blocked.
