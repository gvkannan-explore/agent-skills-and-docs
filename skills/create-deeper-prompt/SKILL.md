---
name: create-deeper-prompt
description: Rewrite a task prompt into a deeper version, not a bigger one, by asking what a top professional would do, start from, use, and check against. Use for /create-deeper-prompt, "make this prompt deeper", or "how would an expert ask for this".
---

# Create Deeper Prompt

The task is the text after the command. If there is none, use the user's previous message. If that is not a task either, ask for one.

Apply this prompt to the task:

> I want a deeper version of this task, not a bigger one. Before rewriting it: (1) say what a top professional in this field would do here that I'm not asking for; (2) name the rawest material they would start from instead of what has already been digested for me; (3) name the specific methods and tools they would use; (4) say what, other than you or me, would show the result is right. Then rewrite my prompt to ask for exactly that.

## How to answer

1. **What a top professional would add.** Name the field first. Give the two or three things that change the result, not a checklist of everything an expert might do.
2. **Rawest material.** Name primary sources by kind and, where you can, by name: the dataset, the source code, the spec, the logs, the original paper, the transcript. Contrast each one with the digested version the user would otherwise get, such as a summary, a blog post, or a dashboard.
3. **Methods and tools.** Name specific ones: a statistical test, a profiler, `git log -S`, a citation index. Avoid general advice like "be thorough".
4. **Independent check.** Name something outside the conversation that can prove the result right or wrong: a test suite, a benchmark, a measurement, a second source, a domain expert, or a prediction you can check later. "I reviewed it" does not count.

Keep each part to a few lines.

Then output the rewritten prompt in a fenced block so the user can copy it. It keeps the user's goal and scope. It asks for the rawest material, methods, and independent check you named. It does not add features the user didn't want. Deeper means better evidence and a stronger check, not more deliverables.

Stop after the rewritten prompt. Do not run the task unless the user asks.
