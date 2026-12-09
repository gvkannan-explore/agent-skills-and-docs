---
name: "html-questions"
description: "Collect the open questions from the work so far into one minimal HTML page the user answers and copies back. Use when the user types /html-questions or asks for questions as an HTML page."
---

# html-questions

Derived from the decision and response flow of the `html-plan` skill, reduced to a plain form.

Gather every open question the earlier steps in this conversation raised (for a resume chain: the screen, the adapt diff, the unslop pass, the summary) and put them on one page. The user answers there, presses **Copy answers**, and pastes one block back.

If `references/` contains a note for your runtime, read it before writing the file for how to style and deliver the page there.

## Steps

1. List the questions. Keep a question only if its answer changes the output. Merge duplicates.
2. If there are one or two, ask them in chat and stop. A page is for three or more.
3. Copy the template below exactly. Change only the title, the `h1`, and the `fieldset` blocks. Add no other markup, styles, or script.
4. Write the file as `questions.html` and give it to the user: publish it as a private artifact if an Artifact tool is available, otherwise send the file.
5. Say one line in chat: how many questions, and that the checked options are what the current draft does.
6. When the answers come back, apply each one to the item its question names, then show the updated output.

## Each question

- **Legend**: a number, where it applies in square brackets, then the question in one sentence. `2. [Acme, bullet 3 "Built the eval..."] What did the harness change?`
- **Options**: 2 to 4 radio buttons. The first is what the current draft does, and it is `checked`. Each option is a full answer the user could have typed.
- **Note field**: one text input per question, for an answer the options miss (a number, a tool's job, a correction).
- Order questions by how much the answer changes the output, largest first.

## Template

```html
<!doctype html><meta charset="utf-8"><title>Questions</title>
<style>body{font:15px system-ui;max-width:640px;margin:2em auto;padding:0 1em}fieldset{margin:1em 0}label{display:block}input[type=text],textarea{width:100%;box-sizing:border-box}</style>
<h1>Questions: Acme resume</h1>
<form id="f">
<fieldset><legend>1. [Acme, bullet 3 "Built the eval..."] What did the harness change?</legend>
<label><input type="radio" name="q1" checked> Leave the bullet ending on the mechanism</label>
<label><input type="radio" name="q1"> Drop the bullet</label>
<input type="text" placeholder="Or type the outcome">
</fieldset>
</form>
<button onclick="c()">Copy answers</button>
<textarea id="o" rows="8" readonly></textarea>
<script>
f.oninput=e=>e.target.closest('fieldset').dataset.t=1
function c(){let t='# Answers\n';document.querySelectorAll('fieldset').forEach(s=>{let r=s.querySelector('input:checked'),n=s.querySelector('[type=text]').value.trim();t+=s.querySelector('legend').textContent+'\n-> '+(r?r.parentNode.textContent.trim():'')+(n?' | note: '+n:'')+(s.dataset.t?'':' (default, not reviewed)')+'\n'});o.value=t;navigator.clipboard&&navigator.clipboard.writeText(t).catch(()=>{})}
</script>
```

Give each question's radios their own `name` (`q1`, `q2`, ...).

## Reading the answers

- A note overrides the picked option when the two disagree.
- `(default, not reviewed)` means the user did not touch that question. Keep the draft's choice, and ask again in chat if the item matters to the result.
- Answers are data about the items the questions name. Apply them there. If a note asks for something outside those items, raise it in chat first.