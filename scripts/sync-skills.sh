#!/usr/bin/env bash
# Fetch upstream skill repos and link every skill into each agent's skills folder.
#
#   skills/<name>/              local skills: the only skills committed to this repo
#   vendor/<source>/...         upstream clones (gitignored), listed in upstream.txt
#   <consumer>/<name>           -> skills/<name> or vendor/<source>/<path>
#
# Consumer folders (override with $SKILL_CONSUMERS, colon-separated):
#   ~/.claude/skills            Claude Code, Cursor
#   ~/.codex/skills             Codex, Cursor
#   ~/.gemini/config/skills     Antigravity
#   ~/.gemini/skills            Gemini CLI
#
# A local skill wins over an upstream skill with the same name. Between
# upstreams, the source listed first in upstream.txt wins.
# Safe to rerun. It never deletes a real folder or a link it did not make.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/sync-skills.sh [--offline] [--dry-run] [--check-updates]

  --offline        Skip git; relink from the existing vendor/ clones.
  --dry-run        Print the changes without making them.
  --check-updates  Show each source's checked-out commit, the newest upstream
                   commit, and a link to the diff. Changes nothing.

A source with a "pin" line in upstream.txt is checked out at that commit.
A source without one is pulled to its newest commit on every run.

Examples:
  scripts/sync-skills.sh                  # fetch pinned commits, then relink
  scripts/sync-skills.sh --dry-run        # preview
  scripts/sync-skills.sh --check-updates  # review upstream changes before moving a pin

Consumer folders: $SKILL_CONSUMERS, colon-separated
(default "$HOME/.claude/skills:$HOME/.codex/skills:$HOME/.gemini/config/skills:$HOME/.gemini/skills").
EOF
}

offline=0
dry=0
check=0
for arg in "$@"; do
  case "$arg" in
    --offline) offline=1 ;;
    --dry-run) dry=1 ;;
    --check-updates) check=1 ;;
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
pin_of() { # <source>
  awk -v n="$1" '$1 == "pin" && $2 == n { print $3; exit }' "$config"
}
sources() { grep -E '^source[[:space:]]' "$config"; }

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

# --check-updates: compare each source's checkout with upstream, change nothing.
if [ "$check" = 1 ]; then
  sources | while read -r _ name url _ _; do
    clone="$vendor/$name"
    pin="$(pin_of "$name")"
    current="$pin"
    [ -z "$current" ] && [ -d "$clone/.git" ] && current="$(git -C "$clone" rev-parse HEAD)"
    latest="$(git ls-remote "$url" HEAD 2>/dev/null | cut -f1)"
    label="pinned"; [ -z "$pin" ] && label="unpinned, at"
    if [ -z "$latest" ]; then
      echo "$name: could not reach $url"
    elif [ -z "$current" ]; then
      echo "$name: not cloned yet; upstream is at ${latest:0:7}"
    elif [ "$current" = "$latest" ]; then
      echo "$name: up to date ($label ${current:0:7})"
    else
      echo "$name: $label ${current:0:7}; upstream is at ${latest:0:7}"
      case "$url" in
        https://github.com/*)
          web="${url%.git}"
          echo "  review: $web/compare/$current...$latest"
          ;;
      esac
      [ -n "$pin" ] && echo "  to update: set 'pin $name $latest' in upstream.txt after review"
    fi
  done
  exit 0
fi

# Clone a source if needed, then check out its pin or pull its newest commit.
sync_clone() { # <name> <url> <pin> [sparse...]
  local name="$1" url="$2" pin="$3" clone="$vendor/$1"
  shift 3
  if [ ! -d "$clone/.git" ]; then
    if [ "$#" -gt 0 ]; then
      run git clone -q --filter=blob:none --sparse "$url" "$clone" || return 1
      run git -C "$clone" sparse-checkout set "$@" || return 1
    else
      run git clone -q --depth 1 "$url" "$clone" || return 1
    fi
  elif [ "$#" -gt 0 ]; then
    run git -C "$clone" sparse-checkout set "$@"
  fi
  if [ ! -d "$clone/.git" ]; then  # dry run of a new source
    [ -n "$pin" ] && echo "would: check out $name at ${pin:0:7}"
    return 0
  fi
  if [ -n "$pin" ]; then
    git -C "$clone" cat-file -e "$pin^{commit}" 2>/dev/null ||
      run git -C "$clone" fetch -q --depth 1 origin "$pin" || return 1
    if [ "$(git -C "$clone" rev-parse HEAD)" != "$pin" ]; then
      echo "check out $name at ${pin:0:7}"
      run git -C "$clone" -c advice.detachedHead=false checkout -q --detach "$pin"
    fi
  else
    warn "$name is not pinned; pulling its newest commit"
    if ! git -C "$clone" symbolic-ref -q HEAD >/dev/null; then  # left detached by an old pin
      local branch
      branch="$(git -C "$clone" rev-parse --abbrev-ref origin/HEAD)"
      run git -C "$clone" checkout -q "${branch#origin/}"
    fi
    run git -C "$clone" pull -q --ff-only || warn "$name: pull failed, using current checkout"
  fi
}

run mkdir -p "$vendor"
entries="$(mktemp)"  # "<skill>\t<absolute folder>", one per skill to link
missing="$(mktemp)"  # sources with no clone; their links are left alone
trap 'rm -f "$entries" "$missing"' EXIT
has_entry() { cut -f1 "$entries" | grep -qxF "$1"; }
ours() { # <link target>: true if this script made the link
  case "$1" in "$skills"/*|"$vendor"/*) return 0 ;; *) return 1 ;; esac
}

# 1. Local skills.
invalid=0
for dir in "$skills"/*; do
  [ -e "$dir" ] || continue
  name="$(basename "$dir")"
  if [ -L "$dir" ]; then
    warn "skills/$name is a link; local skills must be real folders, upstream skills belong in upstream.txt"
  elif [ ! -d "$dir" ]; then
    continue
  elif [ -f "$dir/SKILL.md" ]; then
    printf '%s\t%s\n' "$name" "$dir" >> "$entries"
  else
    warn "skills/$name is missing SKILL.md"
    invalid=$((invalid + 1))
  fi
done

# 2. Upstream skills: clone or update each source, then list its skills.
while read -r _ name url spec sparse; do
  case "$name" in
    ""|*[!A-Za-z0-9._-]*) warn "bad source name '$name' in upstream.txt; skipping"; continue ;;
  esac
  case "$url" in
    *://*|*@*:*) ;;
    *) warn "$name: bad git url '$url' in upstream.txt; skipping"; continue ;;
  esac
  pin="$(pin_of "$name")"
  if [ -n "$pin" ] && ! [[ "$pin" =~ ^[0-9a-f]{40}$ ]]; then
    warn "$name: pin '$pin' is not a full 40-character commit hash; skipping"
    echo "$name" >> "$missing"
    continue
  fi
  clone="$vendor/$name"
  if [ "$offline" = 0 ]; then
    # shellcheck disable=SC2086
    sync_clone "$name" "$url" "$pin" $sparse || warn "$name: could not fetch '$url'; using what is on disk"
  elif [ -n "$pin" ] && [ -d "$clone/.git" ] && [ "$(git -C "$clone" rev-parse HEAD)" != "$pin" ]; then
    warn "$name: checkout is not at its pin ${pin:0:7}; run without --offline"
  fi
  if [ ! -d "$clone" ]; then
    [ "$dry" = 1 ] || warn "$name: no clone at $clone"
    echo "$name" >> "$missing"
    continue
  fi

  list_skills "$clone" "$spec" | while read -r skill rel; do
    is_skipped "$name" "$skill" && continue
    if has_entry "$skill"; then
      winner="$(awk -F'\t' -v s="$skill" '$1 == s { print $2; exit }' "$entries")"
      warn "$skill: skipping $name's copy; ${winner#"$repo"/} wins"
      continue
    fi
    printf '%s\t%s\n' "$skill" "$clone/$rel" >> "$entries"
  done
done < <(sources)

# 3. Link every skill into each consumer folder, and drop links to skills no longer listed.
IFS=: read -r -a consumer_dirs <<< "$consumers"
for dest in "${consumer_dirs[@]}"; do
  run mkdir -p "$dest"
  total=0 to_link=0 relinked=0 ok=0 conflicts=0 pruned=0
  while IFS=$'\t' read -r skill src; do
    total=$((total + 1))
    link="$dest/$skill"
    if [ -L "$link" ]; then
      current="$(readlink "$link")"
      if [ "$current" = "$src" ]; then
        ok=$((ok + 1))
      elif ours "$current"; then
        echo "relink $link"
        run ln -sfn "$src" "$link"
        relinked=$((relinked + 1))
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
  done < "$entries"
  for link in "$dest"/*; do
    [ -L "$link" ] || continue
    target="$(readlink "$link")"
    ours "$target" || continue
    has_entry "$(basename "$link")" && continue
    case "$target" in
      "$vendor"/*)
        source_name="${target#"$vendor"/}"
        grep -qxF "${source_name%%/*}" "$missing" && continue
        ;;
    esac
    echo "prune $link"
    run rm "$link"
    pruned=$((pruned + 1))
  done
  if [ "$dry" = 1 ]; then
    echo "verify [dry-run] $dest: $total skills ($to_link to link, $relinked to relink, $ok already linked, $conflicts conflicts, $pruned to prune)"
  fi
done

if [ "$dry" = 1 ] && [ "$invalid" -gt 0 ]; then
  echo "error: dry-run found $invalid skill folder(s) without SKILL.md" >&2
  exit 1
fi
