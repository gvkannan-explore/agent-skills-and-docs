---
name: "secrets-exposure-audit"
description: "Audit where a project's credentials sit on third-party platforms, what a breach there would cost, and what CI would hand to a stolen repo token. Use before deploying to a host or CI platform, when adding an API key or CI workflow, or on request."
---

# Secrets exposure audit

Assume breach: any secret stored on someone else's platform (host, CI, build service) will leak one day. This audit measures each credential's blast radius and lists what shrinks it.

Derived from Railway's October 2026 incident report (https://blog.railway.com/p/incident-report-october-security-incident): the attacker read build variables and decrypted stored environment variables, going after AI provider keys first.

The CI hardening checks are derived from Aikido Security's wfx-loot report (https://www.aikido.dev/blog/compromised-github-accounts-push-ci-secret-stealer-to-tens-of-thousands-of-repositories): stolen GitHub tokens pushed a workflow that sent `toJSON(secrets)` to an outside endpoint, then forged status checks and rewrote cloud trust policies to persist.

## Safety

- Work from names only: variable name, provider, platform. If a secret's value appears in a file you read, report its location and keep the value out of all output.
- Read-only, and `gh api` calls are GET only. Report the changes; the user makes them at the provider or in repo settings.

## Steps

1. **Build the inventory.** Read `.env.example`, deploy configs (`railway.json`, `vercel.json`, `fly.toml`, Dockerfiles, compose files), CI workflows, infrastructure code, and every environment-variable read in the code. Ask the user for variables set only in platform dashboards. Done when every variable referenced in code or config has a row or is marked non-secret.
2. **Fill each row** using the schema below. A field you cannot establish from the files is `unknown` and goes in the open questions.
3. **Apply every check to every row.**
4. **Apply the CI hardening checks** when the project has `.github/workflows/`. Done when every check is a pass, a finding, or `unknown`.
5. **Report** in the output format.

## Inventory schema

```
credential: <VAR_NAME>
provider: <who issued it>
kind: ai-provider | cloud | database | payment | source-control | other
stored_on: [<platform:environment>, ...]
build_time: yes | no
scope: <what it can do and reach>
lifetime: static | short-lived
spend_cap: <amount> | none | n/a
usage_alert: yes | no | n/a
last_rotated: <date> | unknown
```

## Checks

| Severity | Finding | Fix |
|---|---|---|
| critical | AI provider key with no spend cap | Set a hard cap at the provider |
| high | Secret available at build time (build arg, build variable) | Inject at runtime |
| high | One key shared across projects or environments | Issue one key per project and environment |
| high | Scope wider than the project needs (admin key, org-wide token, source-control app with access to all repos) | Reissue with the narrowest scope |
| medium | Static credential where the provider offers short-lived or OIDC credentials | Switch |
| medium | Metered key with no usage alert | Add an alert |
| medium | `last_rotated` unknown | Rotate once and record the date |
| low | Credential still stored on a platform that no longer deploys the project | Delete it there and revoke it |

## CI hardening checks (GitHub Actions)

Threat: a stolen token with write access pushes a workflow on any branch, and the run reads whatever CI can reach. Each check asks what that run would get.

Evidence, in this order: workflow files and infrastructure code, then repo settings through `gh api`, then the user. A setting none of them establishes is `unknown`.

```
gh api repos/{owner}/{repo}/actions/permissions/workflow   # default GITHUB_TOKEN permission
gh api repos/{owner}/{repo}/actions/secrets                # repo secret names
gh api repos/{owner}/{repo}/environments                   # reviewers, deployment-branch policy
gh api repos/{owner}/{repo}/rulesets                       # branch and push rules
gh api repos/{owner}/{repo}/collaborators                  # who can write
gh api repos/{owner}/{repo}/actions/runners                # self-hosted runners
```

| Severity | Finding | Fix |
|---|---|---|
| critical | Cloud role that CI assumes trusts any branch (OIDC `sub` is `repo:<owner>/<repo>:*`, or has no `sub` condition) | Pin `sub` to an environment or to `ref:refs/heads/<default branch>` |
| critical | Role or key that CI uses can create access keys or edit trust policies (`iam:CreateAccessKey`, `iam:UpdateAssumeRolePolicy`, or the GCP and Azure equivalents) | Remove those permissions |
| high | Secret stored as a repo or org secret, so a workflow on any branch can read it | Move it to an environment with required reviewers and a deployment-branch restriction |
| high | Default `GITHUB_TOKEN` permission is read-write, or a workflow has no `permissions:` block | Set the default to read; declare permissions per job |
| high | Default branch accepts direct pushes, or required status checks accept any source | Ruleset: require a pull request, and pin each required check to the app that produces it |
| high | Classic or long-lived GitHub token with `repo` or `workflow` scope, held by the user, a bot, or a collaborator | Reissue as fine-grained, short-lived, limited to the repos it needs |
| medium | Changes under `.github/` need no review | CODEOWNERS entry for `.github/` with required code-owner review |
| medium | A job that has secrets runs install lifecycle scripts (`npm install` or `npm ci` without `--ignore-scripts`) | Add the flag, or install in a job with no secrets |
| medium | Self-hosted runner that is persistent or carries cloud instance credentials | Use ephemeral runners with no instance role |
| low | Collaborator with write access the project no longer needs | Reduce to read or remove |

Environment protection rules and rulesets depend on the GitHub plan for private repos. When a fix is unavailable on the user's plan, keep the finding and say so.

## Output

1. Findings, most severe first: credential or CI setting, check failed, fix in one line.
2. The inventory.
3. Open questions: every `unknown` field, phrased as a question.

Then ask whether to save the inventory where the user keeps it. `vendor-breach-response` reads it.