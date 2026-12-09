---
name: "whiteboard-defense"
description: "PR-time whiteboard defense: cross-check the branch diff against DECISIONS.md, quiz the user on decisions and failure modes, resolve flags. Use on /whiteboard-defense or before merging shipped work."
metadata:
  credits:
    author: Mitchell Hashimoto
    idea: "The whiteboard defense, his benchmark for responsible AI usage"
---

# Whiteboard defense

Derived from Mitchell Hashimoto's "whiteboard defense" benchmark for responsible AI usage: anyone shipping customer-facing work can explain how it works and defend its decisions at a high level, without line-level recall.

A **defense** runs on one branch before merge. The **record** is `DECISIONS.md` at the repo root: the source of truth for what the user decided and what they assumed when they decided it. The diff is evidence checked against the record. The user owns the record; the agent flags and proposes.

Run the four steps in order. Keep Step 1 findings to yourself until Step 2 is graded, so the quiz tests the user's memory.

## Scope

Defend work that ships. If the branch is a PoC, demo or experiment, say so and stop. If you cannot tell, ask once.

A choice is **hard-to-reverse** when undoing it after production data exists is costly: schemas and migrations, persisted data formats, auth and trust boundaries, public API contracts, regulated behaviour. The defense spends the user's attention on these and on failure modes. Reversible implementation choices pass without questions.

## Step 1: Cross-check

Read the diff against the merge base and every `active` entry in the record.

Give each active entry the diff touches one verdict:

- **holds**: the code matches the decision and the assumption still stands.
- **violated**: the code contradicts the decision.
- **stale**: the decision is intact but its assumption no longer stands.

Then find each **undeclared** choice: a hard-to-reverse choice in the diff with no entry. Append one entry per undeclared choice with `owner: agent`, `status: unreviewed`, stating what was chosen, what was rejected, and the assumption the code relies on. Describe the code as built; the reasoning stays blank for the user to supply in Step 3.

If the repo has no record, create it. Every hard-to-reverse choice is then undeclared.

Done when every touched active entry has a verdict with a file and line, and every hard-to-reverse choice in the diff maps to an entry.

## Step 2: Quiz

Ask one question at a time. The user answers from memory.

- For each hard-to-reverse entry the diff touches: "Why X instead of Y?"
- For the change as a whole: "Where does this fail?"
- For each trust boundary the diff crosses: "What happens if this actor behaves maliciously?"

Ask for a **prediction** each time: what the system does under the failure or attack. A prediction can be checked; a narrative cannot.

Grade each answer against the code, by reading it or by running a test:

- **confirmed**: the code does what the user predicted.
- **contradicted**: the code does something else. Show where.
- **gap**: the user could not answer.

Done when every question has a grade with evidence.

## Step 3: Resolve

Show the Step 1 verdicts and Step 2 grades together. The user resolves each open item one of these ways:

- **Fix the code** so it matches the entry or the prediction.
- **Update the entry**. The user dictates the new decision or assumption text; write it as given.
- **Supersede the entry**: set `status: superseded` and add a one-line reason. Superseded entries stay in the file.
- **Adopt an agent entry**: ask the user for their own reasoning and the assumption behind it, write both in their words, then set `owner: user`, `status: active`.
- **Reject an agent entry**: rework the code, then remove the entry.
- **Close a gap or contradiction**: walk the user through that part of the code, then ask the question again.

On user-owned entries, write only the `flag` line yourself. Decision and assumption text changes only when the user dictates it.

Done when no entry is violated, stale or unreviewed, and every answer is confirmed.

## Step 4: Verdict

Report **Defended** or **Not defended**. If not defended, list each open item with its file and line. Include the `DECISIONS.md` changes in the PR.

## Record format

```markdown
## D-012: Audit events are append-only
- owner: user | agent
- status: active | unreviewed | superseded
- decision: what was chosen
- rejected: the alternatives and why they lost
- assumption: what the user believed when deciding
- revisit-if: what would reopen this
- flag: violated | stale, <file:line>, <reason>
- superseded: <date>, <reason>
```

`flag` is present only while an item is open and is cleared in Step 3. `superseded` is present only on superseded entries. Number new entries from the highest existing ID.
