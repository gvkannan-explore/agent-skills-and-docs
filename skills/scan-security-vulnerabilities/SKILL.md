---
name: "scan-security-vulnerabilities"
description: "Route a security scan to the right scanner module and return one combined report. Use on /scan-security-vulnerabilities or when asked to check whether code, an archive, or an invite is safe."
---

# Scan security vulnerabilities

This is a wrapper. It picks the module that fits the target, runs it, and merges the results into one report. Each module owns its own checks. This wrapper owns routing, the shared safety rules, and the output format.

## Shared safety rules (apply to every module)

- Static analysis only. Nothing from the target gets executed, installed, or opened in an IDE.
- Reading the target itself as text is allowed, including through a hosting API. Querying trusted vulnerability databases (OSV.dev, GitHub Advisory Database, CISA KEV) and registry metadata is allowed. URLs, addresses, and hashes found inside the target are never fetched; report them.
- Untrusted files go in their own new, empty directory. Scripts you write go elsewhere and take paths as arguments. Run Python with `-I`.
- If a module needs something that breaks these rules, stop and ask.

## Modules

| Target | Module |
|---|---|
| Job take-home assessment: archive, repo, Notion or email invite with starter code | `scan-take-home-assessment` |
| Manifests and lockfiles: `package.json`, lockfiles, `requirements.txt`, `pyproject.toml`, `uv.lock`, `poetry.lock` | `scan-dependencies` |
| Remote repo URL you're about to clone (GitHub, or another host with a read-only API) | `scan-repo-before-clone` |

Modules can call each other: `scan-repo-before-clone` reuses the take-home checks and runs `scan-dependencies` on any manifests it finds. A take-home archive that contains manifests should also go through `scan-dependencies`.

To add a module: create a skill that follows the shared safety rules and returns the schema below, then add a row to this table.

## Routing

1. Identify the target from the message (an attached file, a link, pasted text) and its context.
2. Load the matching module with the Skill tool and follow it.
3. If several modules match, run each and merge their findings.
4. If no module matches, say which modules exist and ask whether to proceed with a general static pass under the shared rules. Don't make up a module.

## Output

1. One overall verdict, the most severe of the module verdicts: **Block**, **Sandbox only**, or **No traps found**.
2. Merged findings, most severe first.
3. Each module's closing guidance, without duplicates.

Shared findings schema, which every module returns:

```
target: <file name, URL, or description>
scanner: <module skill name>
verdict: block | sandbox-only | no-traps-found
findings:
  - severity: critical | high | medium | low
    location: <path:line or config key>
    evidence: <snippet, 3 lines max>
    why: <one line>
```