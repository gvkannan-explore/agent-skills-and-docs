#!/usr/bin/env bash
# Pull upstream skill repos and link every skill into each agent's skills folder.
#
#   vendor/<source>/...            upstream clones (gitignored)
#   skills/<name> -> ../vendor/... upstream skills, linked per upstream.txt
#   skills/<name>/                 local skills (real folders always win)
#   ~/.claude/skills/<name>        -> skills/<name>   (Claude Code, Cursor)
#   ~/.codex/skills/<name>         -> skills/<name>   (Codex, Cursor)
#   ~/.gemini/config/skills/<name> -> skills/<name>   (Antigravity)
#   ~/.gemini/skills/<name>        -> skills/<name>   (Gemini CLI)
#
# Safe to rerun. It never deletes a real folder or a link it did not make.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/sync-skills.sh [--offline] [--dry-run]

  --offline   Skip git clone/pull; relink from the existing vendor/ clones.
  --dry-run   Print the changes without making them.

Examples:
  scripts/sync-skills.sh              # pull upstreams, then relink
  scripts/sync-skills.sh --dry-run    # preview

Sources live in upstream.txt. Consumer folders: $SKILL_CONSUMERS, colon-separated
(default "$HOME/.claude/skills:$HOME/.codex/skills:$HOME/.gemini/config/skills:$HOME/.gemini/skills").
EOF
}

offline=0
dry=0
for arg in "$@"; do
  case "$arg" in
    --offline) offline=1 ;;
    --dry-run) dry=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "error: unknown flag '$arg'. Run with --help." >&2; exit 2 ;;
  esac
done

repo="$(cd "$(dirname "$0")/.." && pwd)"
config="$repo/upstream.txt"
skills="$repo/skills"
vendor="$repo/vendor"
consumers="${SKILL_CONSUMERS:-$HOME/.claude/skills:$HOME/.codex/skills:$HOME/.gemini/config/skills:$HOME/.gemini/skills}"

run() {
  if [ "$dry" = 1 ]; then echo "would: $*"; else "$@"; fi
}
warn() { echo "warn: $*" >&2; }

is_skipped() { # <source> <skill>
  grep -qE "^skip[[:space:]]+$1[[:space:]]+$2([[:space:]]|$)" "$config"
}

# Print "<name> <path relative to the clone>" for each skill of a source.
list_skills() { # <clone dir> <list spec>[,<list spec>...]
  local dir="$1" spec
  for spec in $(echo "$2" | tr , ' '); do
  case "$spec" in
    dir:*)
      local base="${spec#dir:}"
      for f in "$dir/$base"/*/SKILL.md; do
        [ -f "$f" ] || continue
        local rel="${f#"$dir"/}"
        rel="${rel%/SKILL.md}"
        echo "$(basename "$rel") $rel"
      done
      ;;
    manifest:*)
      jq -r '.skills[]' "$dir/${spec#manifest:}" | while read -r p; do
        p="${p#./}"
        [ -f "$dir/$p/SKILL.md" ] || continue
        echo "$(basename "$p") $p"
      done
      ;;
    *) warn "unknown list '$spec' in upstream.txt" ;;
  esac
  done
}

run mkdir -p "$vendor"
planned="$(mktemp)"  # skills a dry run would link, so later steps treat them as present
unlinked="$(mktemp)"  # links step 0 removed (or would remove, in a dry run)
trap 'rm -f "$planned" "$unlinked"' EXIT
exists() { [ -e "$skills/$1" ] || [ -L "$skills/$1" ] || grep -qx "$1" "$planned"; }

# 0. Drop links to a skill that upstream.txt now skips, so another source can take the name.
for link in "$skills"/*; do
  [ -L "$link" ] || continue
  case "$(readlink "$link")" in
    ../vendor/*/*)
      source_name="$(readlink "$link")"
      source_name="${source_name#../vendor/}"
      source_name="${source_name%%/*}"
      if is_skipped "$source_name" "$(basename "$link")"; then
        echo "unlink skills/$(basename "$link") (now skipped from $source_name)"
        run rm "$link"
        basename "$link" >> "$unlinked"
      fi
      ;;
  esac
done

# 1. Clone or pull each source, then link its skills into skills/.
grep -E '^source[[:space:]]' "$config" | while read -r _ name url spec sparse; do
  case "$name" in
    ""|*[!A-Za-z0-9._-]*) warn "bad source name '$name' in upstream.txt; skipping"; continue ;;
  esac
  case "$url" in
    *://*|*@*:*) ;;
    *) warn "$name: bad git url '$url' in upstream.txt; skipping"; continue ;;
  esac
  clone="$vendor/$name"
  if [ "$offline" = 0 ]; then
    if [ -d "$clone/.git" ]; then
      # shellcheck disable=SC2086
      [ -n "$sparse" ] && run git -C "$clone" sparse-checkout set $sparse
      run git -C "$clone" pull -q --ff-only || warn "$name: pull failed, using current checkout"
    elif [ -n "$sparse" ]; then
      # shellcheck disable=SC2086
      run git clone -q --filter=blob:none --sparse "$url" "$clone" &&
        run git -C "$clone" sparse-checkout set $sparse ||
        { warn "$name: clone of '$url' failed; skipping"; continue; }
    else
      run git clone -q --depth 1 "$url" "$clone" ||
        { warn "$name: clone of '$url' failed; skipping"; continue; }
    fi
  fi
  [ -d "$clone" ] || { warn "$name: no clone at $clone"; continue; }

  list_skills "$clone" "$spec" | while read -r skill rel; do
    is_skipped "$name" "$skill" && continue
    link="$skills/$skill"
    target="../vendor/$name/$rel"
    if grep -qx "$skill" "$unlinked"; then
      echo "link skills/$skill -> $target"
      run ln -sfn "$target" "$link"
      echo "$skill" >> "$planned"
    elif [ -L "$link" ]; then
      current="$(readlink "$link")"
      [ "$current" = "$target" ] && continue
      case "$current" in
        ../vendor/"$name"/*) run ln -sfn "$target" "$link" ;;
        *) warn "$skill: already linked to $current; skipping $name's copy" ;;
      esac
    elif [ -e "$link" ]; then
      warn "$skill: local folder wins over $name's copy"
    else
      echo "link skills/$skill -> $target"
      run ln -s "$target" "$link"
      echo "$skill" >> "$planned"
    fi
  done
done

# 2. Drop skills/ links whose upstream folder is gone.
# Only links into vendor/<source>/ whose clone exists; a missing clone is not "gone".
for link in "$skills"/*; do
  [ -L "$link" ] && [ ! -e "$link" ] || continue
  target="$(readlink "$link")"
  case "$target" in
    ../vendor/*/*) ;;
    *) warn "skills/$(basename "$link") is a broken link not made by this script; leaving it"; continue ;;
  esac
  source_dir="${target#../vendor/}"
  source_dir="$vendor/${source_dir%%/*}"
  if [ -d "$source_dir/.git" ]; then
    echo "prune skills/$(basename "$link") (gone upstream)"
    run rm "$link"
  else
    warn "skills/$(basename "$link"): clone $source_dir is missing; run without --offline to restore it"
  fi
done

# 3. Link every skill into each consumer folder, and drop links to removed skills.
verify_errors=0
IFS=: read -r -a consumer_dirs <<< "$consumers"
for dest in "${consumer_dirs[@]}"; do
  run mkdir -p "$dest"
  total=0
  to_link=0
  ok=0
  conflicts=0
  pruned=0
  invalid=0
  for skill in $( (cd "$skills" && ls -d */ 2>/dev/null | tr -d /; cat "$planned") | sort -u ); do
    total=$((total + 1))
    src="$skills/$skill"
    link="$dest/$skill"
    if ! grep -qx "$skill" "$planned" && [ ! -f "$src/SKILL.md" ]; then
      warn "$src is missing SKILL.md"
      invalid=$((invalid + 1))
      verify_errors=$((verify_errors + 1))
    fi
    if [ -L "$link" ]; then
      if [ "$(readlink "$link")" = "$src" ]; then
        ok=$((ok + 1))
      else
        warn "$link points elsewhere; leaving it"
        conflicts=$((conflicts + 1))
      fi
    elif [ -e "$link" ]; then
      warn "$link is a real folder; leaving it"
      conflicts=$((conflicts + 1))
    else
      echo "link $link"
      run ln -s "$src" "$link"
      to_link=$((to_link + 1))
    fi
  done
  for link in "$dest"/*; do
    if [ -L "$link" ] && [ ! -e "$link" ]; then
      case "$(readlink "$link")" in
        "$skills"/*)
          exists "$(basename "$link")" && continue
          echo "prune $link"
          run rm "$link"
          pruned=$((pruned + 1))
          ;;
      esac
    fi
  done
  if [ "$dry" = 1 ]; then
    echo "verify [dry-run] $dest: $total skills ($to_link to link, $ok already linked, $conflicts skipped/conflicts, $pruned to prune, $invalid invalid)"
  fi
done

if [ "$dry" = 1 ] && [ "$verify_errors" -gt 0 ]; then
  echo "error: dry-run verification failed with $verify_errors invalid skill target(s)" >&2
  exit 1
fi
