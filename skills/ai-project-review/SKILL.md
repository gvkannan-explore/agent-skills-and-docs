---
name: ai-project-review
description: Plan or vet an AI/ML project idea against Omar Khattab's impactful-research guidelines and the Project Ideas Register. Use when the user proposes, scopes, or reprioritizes a project.
---

# Impact-driven project planning

Derived from Omar Khattab, "Impactful AI Research" (Sept 2024): https://github.com/okhat/blog/blob/main/2024.09.impact.md

## 1. Cross-check the register first
- Find the Project Ideas Register and list the existing projects this idea overlaps with.
- Default question: can this become a new phase, module, or write-up of an existing project instead of a new repo? (Khattab: invest in projects, not one-offs.)
- If it overlaps, say which project it would join and what it adds. Don't merge anything without asking.

## 2. Score the idea (short answers, one line each)
- **Timely:** Will this matter in 2–3 years without being mainstream yet?
- **Headroom:** Is a large gain plausible (around 20x faster or 30% better), rather than a marginal one?
- **Fanout:** Who else benefits downstream from it: other projects of his, practitioners, target employers?
- **Two steps ahead:** What's the obvious approach most people will take, and where will it get stuck? Aim the project at that sticking point.
- **Fast feedback:** What's the smallest version that gives a signal within one build session?

If an answer rests on something he hasn't stated, phrase it as a question ("what if…?"), not as a conclusion.

## 3. Set adoption milestones
0. **Usable:** someone else can clone it and reproduce the result.
1. **Useful:** the README and examples are built around a real practitioner problem.
2. **Approachable:** there's a quickstart a new user can finish in about 10 minutes.
3. **Make the case:** a concrete comparison shows why the obvious alternative falls short.
4+. **Grow:** modular pieces others could extend; only plan these once 0–3 exist.

## 4. Define the pitch and the next step
- **Claim:** one concrete, disagreeable sentence the release would lead with.
- **Next investment:** the follow-on write-up or feature that builds on the same artifact.
- Results get presented in his Databricks AI Index–style layout.

## Output
One compact plan: register match → scores → milestones 0–3 with rough build sessions → claim → next investment → open questions. No extra scope he didn't ask for.
