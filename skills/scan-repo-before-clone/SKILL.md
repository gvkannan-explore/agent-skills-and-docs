---
name: "scan-repo-before-clone"
description: "Vet a remote git repository (GitHub URL) for malware traps and trust signals by reading it through the API, before anything is cloned. Use alone or via scan-security-vulnerabilities."
---

# Scan repo before clone

This is a module of `scan-security-vulnerabilities` and follows its shared safety rules. It also works on its own.

## Hard rule: don't clone yet

- Read the repo through the hosting API as text. Prefer `gh api` if it's available; otherwise use web fetch on `api.github.com` and `raw.githubusercontent.com`.
- Don't run `git clone`, `git fetch`, or `git submodule` against the target during the scan.
- Don't fetch URLs found inside the repo's files. Report them.
- For GitLab, Bitbucket, or other hosts, use their equivalent read-only API. If none is reachable, say so and stop.

## Step 1: Trust signals

From `gh api repos/OWNER/REPO` and `gh api users/OWNER`:

- Repo age vs. activity: a brand-new repo, or a burst of stars and forks in a few days.
- Owner account age, public repos, and whether it matches the organization it claims to be.
- Fork or copy of a popular project under a look-alike owner or name.
- Commit history: a single squashed commit, recent force-pushes, or authors whose emails don't match the owner.
- Releases that ship prebuilt binaries or archives instead of source.
- Private repo shared one-on-one through an invite (common in fake-recruiter campaigns).

## Step 2: File tree

Get the full tree with `gh api repos/OWNER/REPO/git/trees/HEAD?recursive=1`. Then read, as text, every file in these places:

- `.gitmodules`: submodule URLs, especially ones using `file://`, `ext::`, relative paths, or other hosts. Several clone-time code-execution bugs in git have gone through submodules.
- `.gitattributes`: `filter=` entries and Git LFS. A filter only runs if the user's config defines it, but LFS runs on checkout.
- `.githooks/`, `.husky/`, `hooks/`, and any README or setup instruction telling you to run `git config core.hooksPath ...`.
- Every auto-run location and payload pattern from `scan-take-home-assessment` Steps 2 and 3. Load that skill and apply those tables to the fetched file contents.
- Large or binary files in source directories, and files with very long lines.

Fetch file contents with `gh api repos/OWNER/REPO/contents/PATH -H 'Accept: application/vnd.github.raw'`. Save them into a new, empty scan directory, then grep there.

## Step 3: Dependencies

If the tree has manifests or lockfiles, fetch them into the scan directory and run `scan-dependencies` on them.

## Step 4: Report

Verdict first, using the wrapper's terms: **Block**, **Sandbox only**, or **No traps found**.

Then findings, most severe first: severity, `path:line` or API field, evidence, and why it matters.

End with the safe-clone recipe (always include), to run in a sandbox with no credentials:

```
GIT_LFS_SKIP_SMUDGE=1 git clone --no-recurse-submodules \
  -c core.hooksPath=/dev/null -c protocol.file.allow=never \
  https://github.com/OWNER/REPO.git
```

Also: keep git itself up to date, review `.gitmodules` before any `git submodule update`, and install dependencies with `--ignore-scripts`.

## When called by scan-security-vulnerabilities

After the prose report, return the findings in the wrapper's shared schema with `scanner: scan-repo-before-clone`.