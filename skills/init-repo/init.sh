#!/usr/bin/env bash
# Bootstrap the current folder as a new Python repository from this skill's assets.
#   bash init.sh --name <project> --description <sentence> [--package <name>] [--ml]
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: bash init.sh --name <project> --description <sentence> [--package <name>] [--ml]

  --name         Project name for pyproject.toml, README, and GLOSSARY (letters, digits, . _ -)
  --description  One-sentence project description
  --package      Python package name (default: --name in snake_case)
  --ml           Add the ML layer: ignore datasets/ and experiment_runs/, add notebooks/

Run it from the folder to initialize. The folder may already hold .git/, a README,
or a LICENSE; existing README and LICENSE files are kept. Everything is staged,
nothing is committed.

Example:
  bash init.sh --name news-ranker --description "Ranks news articles for a reader." --ml
EOF
}

name='' description='' package='' ml=0
while (($#)); do
    case "$1" in
        --name) name=${2:?--name needs a value}; shift 2 ;;
        --description) description=${2:?--description needs a value}; shift 2 ;;
        --package) package=${2:?--package needs a value}; shift 2 ;;
        --ml) ml=1; shift ;;
        -h | --help) usage; exit 0 ;;
        *) echo "error: unknown argument '$1'. Run with --help." >&2; exit 2 ;;
    esac
done
if [[ -z "$name" || -z "$description" ]]; then
    echo 'error: --name and --description are required. Run with --help.' >&2
    exit 2
fi
if [[ ! "$name" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "error: --name '$name' may hold only letters, digits, '.', '_', and '-'." >&2
    exit 2
fi
package=${package:-$(printf '%s' "$name" | tr 'A-Z.-' 'a-z__')}
if [[ ! "$package" =~ ^[a-z_][a-z0-9_]*$ ]]; then
    echo "error: package '$package' is not a lowercase Python identifier. Pass --package." >&2
    exit 2
fi

blockers=()
for entry in .[!.]* ..?* *; do
    [[ -e "$entry" || -L "$entry" ]] || continue
    case "$entry" in
        .git | .DS_Store | README | README.* | LICENSE | LICENSE.*) ;;
        *) blockers+=("$entry") ;;
    esac
done
if ((${#blockers[@]})); then
    echo 'error: this folder must be empty apart from .git/, a README, or a LICENSE. Found:' >&2
    printf '  %s\n' "${blockers[@]}" >&2
    exit 1
fi

skill_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
kept=()
for existing in README* LICENSE*; do
    [[ -e "$existing" ]] && kept+=("$existing")
done
rsync -a --ignore-existing "$skill_dir/assets/" .
mv '{{PACKAGE}}' "$package"

if ((ml)); then
    cat "$skill_dir/ml/gitignore.append" >> .gitignore
    cp -R "$skill_dir/ml/notebooks" .
    ML_LAYOUT=$(cat "$skill_dir/ml/agents-layout.append") \
        perl -0pi -e 's/\n\n## Code\n/\n$ENV{ML_LAYOUT}\n\n## Code\n/' AGENTS.md
    cat >> pyproject.toml <<'EOF'

[tool.ruff.lint.isort]
# The git-ignored datasets/ data folder would otherwise make the datasets
# library sort as first-party in checkouts that have the folder.
known-third-party = ["datasets"]
EOF
fi

# Values come from the environment, so perl never interprets their characters.
export PROJECT_NAME="$name" DESCRIPTION="$description" PACKAGE="$package"
find . -path ./.git -prune -o -type f -print0 | xargs -0 perl -pi -e '
    s/\{\{PROJECT_NAME\}\}/$ENV{PROJECT_NAME}/g;
    s/\{\{DESCRIPTION\}\}/$ENV{DESCRIPTION}/g;
    s/\{\{PACKAGE\}\}/$ENV{PACKAGE}/g;
'

[[ -d .git ]] || git init --quiet --initial-branch=main
uv lock
uv sync --locked --group lint
bash scripts/install-gitleaks.sh
bash scripts/setup-hooks.sh
git add -A
bash bins/ci_tasks/perform_ci.sh

printf '\nInitialized %s (package %s, ML layer: %s). Everything is staged; nothing is committed.\n' \
    "$name" "$package" "$( ((ml)) && echo on || echo off)"
if ((${#kept[@]})); then
    printf 'Kept existing: %s\n' "${kept[*]}"
fi
