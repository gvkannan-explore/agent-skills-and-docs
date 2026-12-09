---
name: "scan-abuse-exposure"
description: "Statically audit one of the user's own projects for trial, promo, and paid-compute abuse paths (signup farming, session resale, cost runaway, off-purpose use). Use alone or via scan-security-vulnerabilities."
---

# Scan abuse exposure

This is a module of `scan-security-vulnerabilities` and follows its shared safety rules. It also works on its own.

The other modules ask "will this code hurt me?" This one asks "can a stranger spend my money or resell my app?" The target is a project the user built that puts something costly (LLM tokens, GPU time, a paid API) behind a user-facing surface.

Derived from: a post by the ChatPRD team describing three fraud cases they saw (promo-farming reseller that proxied authenticated sessions; trial accounts on restarted cards hammering the most expensive models; a regional cluster using trials as a free general chatbot). Pasted by the repo owner on 2026-11-10; no link was given. Add the link here if one turns up.

## Hard rule: read, don't probe

- Read code, config, and infra files as text. Don't send requests to the deployed app, create test accounts, or try a bypass against a live system. If a finding can only be confirmed by a live test, say so and leave the test to the user.
- Don't write working exploit steps into the report. Name the gap and the fix.

## Step 1: Map what costs money

List every code path that triggers spend: LLM provider calls, self-hosted inference (vLLM, Modal, SageMaker), paid third-party APIs, storage or egress a user can inflate. For each, record the route or entry point, who can reach it (anonymous, trial, paid), and which request fields the caller controls (model name, max tokens, system prompt, file size, batch size).

Then note which of these features exist: signup, free trial, promo or invite codes, billing, sessions. Skip the checks in Step 2 for features the project doesn't have, and say which were skipped.

## Step 2: Checks

### A. Signup and trial farming

| Check | Flag when |
|---|---|
| Email | No verification before trial starts; no disposable-domain or plus-alias handling |
| Signup rate | No per-IP or per-device limit on account creation; no bot challenge on the signup route |
| Trial identity | Trial eligibility keyed only on email or account ID, so a new account or a cancelled-and-restarted card gets a fresh trial. Expect a durable key such as the payment-method fingerprint |
| Promo codes | Reusable across accounts, no expiry, no redemption cap, guessable format, stackable, or no rate limit on the redeem route |

### B. Session resale and proxying

| Check | Flag when |
|---|---|
| Concurrency | No cap on simultaneous sessions per account; tokens that never expire or can't be revoked |
| Shape of use | Nothing records distinct IPs, ASNs, or user agents per account, so one account serving many end users looks normal |
| Per-account rate | Limits exist per IP only, or not at all, on the costly routes from Step 1 |
| Cross-origin use | Costly routes accept a session cookie with no origin or CSRF check |

### C. Cost runaway

| Check | Flag when |
|---|---|
| Unauthenticated spend | Any Step 1 route reachable with no auth, or a provider key shipped in client code or a public repo |
| Caller-controlled cost | Client can set the model, max tokens, or context size with no server-side allowlist or clamp |
| Tier gating | Trial or free accounts can reach the most expensive model or the largest limits |
| Hard caps | No per-user daily cap and no global daily cap enforced in code; no budget limit set on the provider account |
| Alerting | No spend or velocity alert; or alerts can be muted with no expiry |
| Caching | Prompt caching is assumed but nothing measures cache-hit rate, so a caching bug would go unseen |
| Kill switch | No way to disable one account, one cohort, or the trial tier without a deploy |

### D. Off-purpose use

| Check | Flag when |
|---|---|
| Passthrough | A route forwards user text to the model with a user-supplied or empty system prompt, making the app a free general chatbot |
| Scope | No check that requests fit the product's purpose on the free tier, and no output or turn limits that make off-purpose use unattractive |
| Cohort view | Usage can't be grouped by country, ASN, or signup source, so a cluster can't be seen or cut off |

## Step 3: Report

Verdict first, using the wrapper's terms:

- **Block**: unauthenticated spend, an exposed provider key, or no hard cap anywhere on a public deployment. Don't launch or share the link publicly.
- **Sandbox only**: caps exist but trial, promo, session, or alerting gaps remain. Fine for private or invite-only use.
- **No traps found**: nothing above.

Then findings, most severe first: severity, `file:line` or config key, evidence, why it matters, and the smallest fix. Order fixes by cost avoided per hour of work; a provider-side budget limit and a global daily cap usually come first.

State what couldn't be judged from the code alone (provider dashboard settings, billing-platform rules, deployed env vars) as questions for the user, not as findings.

## When called by scan-security-vulnerabilities

After the prose report, return the findings in the wrapper's shared schema with `scanner: scan-abuse-exposure`.