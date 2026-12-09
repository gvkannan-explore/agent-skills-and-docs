# {{PROJECT_NAME}}

{{DESCRIPTION}}

## Guardrails

**Guardrail**:
An automated check that blocks a commit, push, or CI run.
_Avoid_: gate, policy

**Privacy finding**:
A personal path, real email, known local identity, or private file in Git content or metadata.
_Avoid_: PII hit, leak

**Repository identity**:
The owner's GitHub login and private noreply address, used as author and committer for every commit.
_Avoid_: anonymous identity, bot user, placeholder author
