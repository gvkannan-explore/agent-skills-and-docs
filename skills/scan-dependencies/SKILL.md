---
name: "scan-dependencies"
description: "Statically audit dependency manifests and lockfiles (npm, pnpm, yarn, pip, uv, poetry) for known CVEs and supply-chain red flags without installing anything. Use alone or via scan-security-vulnerabilities."
---

# Scan dependencies

This is a module of `scan-security-vulnerabilities` and follows its shared safety rules. It also works on its own.

## Hard rule: resolve nothing, install nothing

- Don't run `npm install`, `npm ci`, `pip install`, `uv sync`, `poetry install`, or anything else that resolves or builds packages. A build step can run `setup.py` or install scripts.
- Allowed: reading manifests and lockfiles as text, and querying trusted vulnerability databases (OSV.dev, GitHub Advisory Database, CISA KEV) and package registries' metadata.
- Don't fetch URLs that appear inside the target, such as git or tarball dependency URLs. Report them.

## Step 1: Inventory

Find every manifest and lockfile, including nested workspaces: `package.json`, `package-lock.json`, `npm-shrinkwrap.json`, `pnpm-lock.yaml`, `yarn.lock`, `requirements*.txt`, `constraints*.txt`, `pyproject.toml`, `poetry.lock`, `uv.lock`, `Pipfile.lock`, `setup.cfg`, `setup.py` (read only).

Record, per ecosystem: whether a lockfile exists, how many direct and transitive dependencies there are, and which are dev-only.

## Step 2: Known vulnerabilities

Use the first option that's installed:

1. `osv-scanner scan source -r <dir>` (or `osv-scanner --lockfile=<file>`). Reads lockfiles only.
2. npm: `npm audit --package-lock-only --json` in a copy of just the manifest and lockfile. This sends the lockfile to the registry and doesn't install.
3. pip: `pip-audit -r <file> --disable-pip --no-deps`, only when every requirement is pinned with `==`. Without `--disable-pip`, pip-audit builds a venv and can run package code, so skip it.
4. Otherwise: look up direct dependencies one by one on osv.dev or the GitHub Advisory Database with web fetch, and say the transitive tree wasn't covered.

For each hit, note whether the vulnerable code path is plausibly reachable (runtime vs dev-only, server vs build tooling) and whether the CVE is on CISA KEV.

## Step 3: Supply-chain red flags

| Check | Flag when |
|---|---|
| Lockfile | Missing, or doesn't match the manifest |
| Pinning | Ranges (`^`, `~`, `*`, `latest`, `>=`) with no lockfile; pip requirements without `--hash` (expected setup: `pip-compile --generate-hashes`) |
| Sources | Dependencies from git URLs, tarball URLs, local paths, or a `resolved` URL outside the official registry; `.npmrc` / `pip.conf` / `--index-url` / `--extra-index-url` registry overrides (dependency-confusion risk) |
| Integrity | Lockfile entries with no `integrity` / hash |
| Install scripts | `hasInstallScript: true` entries in `package-lock.json`, or `requiresBuild` in pnpm; list each package |
| Freshness | A pinned version published less than 72 hours ago (the install-cooldown window). Check registry metadata only if a version looks new or unfamiliar |
| Typosquats | Names one edit away from a popular package, scope swaps (`@types-x` vs `@types/x`), or `-js`/`-py` suffix variants of well-known names |
| Abandonment | Direct dependencies with a deprecated notice, an archived repo, or a recent maintainer change right before a new release |

## Step 4: Report

Verdict first, using the wrapper's terms:

- **Block**: a known-malicious package, a critical or KEV-listed CVE on a reachable path, or a confirmed typosquat.
- **Sandbox only**: unreachable or dev-only CVEs, unpinned or unhashed installs, install scripts from unfamiliar packages, versions inside the cooldown window.
- **No traps found**: nothing above.

Then findings, most severe first: severity, `file:line` or `package@version`, evidence, why it matters, and the fix (the safe version to bump to, pin, or remove).

State which tool from Step 2 was used and what it didn't cover.

## When called by scan-security-vulnerabilities

After the prose report, return the findings in the wrapper's shared schema with `scanner: scan-dependencies`.