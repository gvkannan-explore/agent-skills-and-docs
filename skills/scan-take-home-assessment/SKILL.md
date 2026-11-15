---
name: "scan-take-home-assessment"
description: "Statically audit a job take-home assessment (archive, repo, or invite) for malware traps before anything is run. Use when a take-home or coding test is shared, or when scan-security-vulnerabilities routes to it."
---

# Scan take-home assessment

Derived from @chetanMTB's posts on fake job-interview malware (X, 10/9/26 and 11/9/26): a tarball that shipped `.git` with hidden hooks piping a remote script into `sh`, and a loader that reads a TRON wallet memo, swaps the two halves of a BSC transaction hash, then fetches that transaction's input data, decrypts it and runs it.

This is a module of `scan-security-vulnerabilities`. It also works on its own.

## Hard rule: nothing from the target runs

- Don't run `npm`/`yarn`/`pnpm`/`pip install`, `node`, `python`, `make`, or `docker` on the target.
- Don't run **any** `git` command inside the extracted tree. `git status` alone can fire `core.fsmonitor`, and checkout can fire smudge filters. Read `.git/` as plain text.
- Don't open the target in an IDE.
- Don't fetch URLs, wallet addresses, or transaction hashes you find. Report them.
- Any script you write goes in a separate directory and takes the target path as an argument. Run Python with `-I`.

## Step 0: Screen the invite

If the invite or recruiter context isn't in the conversation, ask for it in one batch (sender, channel, company, role, how the code was delivered). Flag:

- unsolicited recruiter, or a sender domain that doesn't match the company's official site
- crypto, web3, or DeFi company
- code delivered as an archive or Notion attachment instead of a repo in the company's GitHub org
- instructions like "just run `npm install && npm start`"
- time pressure
- a stack that doesn't fit the role (for example, a React/Node test for an ML Engineer role)

## Step 1: Extract safely

1. List the contents before extracting: `tar -tzvf FILE` or `unzip -l FILE`.
2. Stop and report if any entry has an absolute path, contains `..`, or is a symlink or hardlink that points outside the archive.
3. Extract into a new, empty directory: `mkdir -p /tmp/scan/target && tar --no-same-owner --no-same-permissions -xzf FILE -C /tmp/scan/target`, or `unzip -q FILE -d /tmp/scan/target`.
4. Inventory every file, dotfiles included: `find /tmp/scan/target -type f | sort`.

## Step 2: Check every place code runs automatically

| Location | What to look for |
|---|---|
| `.git/hooks/*` | Any file that doesn't end in `.sample`. Read it in full. |
| `.git/config` | `hooksPath`, `fsmonitor`, `sshCommand`, `askpass`, `pager`, `editor`, `gpg.program`, `diff.external`, `filter.*.smudge/clean`, and `[alias]` entries starting with `!` |
| `.gitattributes` | `filter=` or `diff=` entries pointing to the config items above |
| `.husky/`, `.git/hooks` paths named in `package.json` | Hook scripts |
| `package.json` | `preinstall`, `install`, `postinstall`, `prepare`, `prestart`, and `pre*` scripts; dependencies pulled from git or tarball URLs; an unusual `main` |
| `.npmrc`, `.yarnrc*` | Registry overrides, `ignore-scripts=false` |
| `.vscode/tasks.json`, `.vscode/settings.json` | `"runOn": "folderOpen"`, `terminal.integrated.*` |
| `.devcontainer/` | `postCreateCommand`, `postStartCommand`, `initializeCommand` |
| `.envrc`, `Makefile`, `docker-compose*`, `Dockerfile` | Commands that run on entering the folder or at build time |
| Python: `setup.py`, `pyproject.toml` build backend, `conftest.py`, `sitecustomize.py`, `*.pth`, top-level `__init__.py` | Code that runs on install, on test, or on import |

## Step 3: Hunt for payloads

Use `rg -n` if it's installed, otherwise `grep -rnI`, across the whole tree including dotfiles:

- Execution: `eval\(|new Function|child_process|execSync|spawn\(|vm\.run|exec\(`
- Remote fetch-and-run: `curl[^|]*\|\s*(ba)?sh|wget[^|]*\|\s*sh|require\(['"]https?:|import\(['"]https?:`
- Obfuscation: `Buffer\.from\([^)]*base64|atob\(|fromCharCode|\\x[0-9a-f]{2}.{0,4}\\x[0-9a-f]{2}`, and `_0x[0-9a-f]{4}` identifiers
- Blockchain loaders: `tronweb|trongrid|tronscan|bsc-dataseed|bscscan|binance|ethers|web3|getTransaction|memo|infura|alchemy`
- Credential targets: `\.ssh|id_rsa|id_ed25519|\.aws|credentials|keychain|Login Data|Local State|wallet|metamask|phantom|exodus`
- Hidden code: lines longer than 500 characters (`awk 'length > 500 {print FILENAME":"FNR": "length}'`), and code pushed off-screen by whitespace (`\S\s{150,}\S`). Check config files like `tailwind.config.js`, `postcss.config.js`, and `server/config/*` with extra care.

In a React/Express or Python take-home, legitimate code rarely needs any of these. Treat every hit as suspicious until you've read the surrounding code.

## Step 4: Decode without running

- Base64 or hex: decode to a file in the scan directory and read it. Never pipe it to an interpreter.
- Swapped or encoded identifiers (for example, a hash split and reordered): reconstruct them on paper and report the result. Don't look them up.
- Encrypted blobs: report the key or algorithm if it's visible in the code. Don't decrypt payloads that are fetched at runtime.

## Step 5: Report

Give the verdict first:

- **Block**: a confirmed auto-run trap or payload. Don't run it anywhere you care about. Reply to the recruiter only through the company's official channels.
- **Sandbox only**: suspicious but unconfirmed.
- **No traps found**: a static scan can still miss things, so the sandbox recipe still applies.

Then list findings, most severe first, each as: severity (critical/high/medium/low), `file:line`, a short evidence snippet (under 3 lines), and why it matters.

End with:

- **Sandbox recipe** (always include): use a fresh cloud VM or a Codespace on a throwaway account with no SSH keys, cloud credentials, or browser sessions; `rm -rf .git && git init`; `git config --global core.hooksPath /dev/null`; `npm install --ignore-scripts`; VS Code in Restricted Mode; no coding agent with auto-approve on the host.
- **If it already ran** (include only if the user says it did): disconnect the machine; rotate SSH keys, cloud keys, and GitHub tokens; sign out of browser sessions; move wallet funds from a clean device.

## When called by scan-security-vulnerabilities

After the prose report, return the findings in the wrapper's shared schema with `scanner: scan-take-home-assessment`.