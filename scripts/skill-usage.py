#!/usr/bin/env python3
"""Count skill use from Claude Code and Codex session logs.

Reads the logs the agents already keep; it adds no tracking of its own.

  ~/.claude/projects/**/*.jsonl   /command, Skill tool calls, Read of a SKILL.md
  ~/.codex/sessions/**/*.jsonl    $skill mentions, shell reads of a SKILL.md

Reads of SKILL.md inside this repo's own sessions are skill authoring, not use,
so they are left out. So are the reads of a session that reads more than
--survey different skills: that is a review of skills, not use of them.

Examples:
  scripts/skill-usage.py                 # last 30 days
  scripts/skill-usage.py --days 90
  scripts/skill-usage.py --json > usage.json
"""

import argparse
import collections
import datetime as dt
import glob
import json
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILLS = os.path.join(REPO, "skills")
REPO_SLUG = REPO.replace("/", "-").replace(".", "-")

SKILL_PATH = re.compile(r"/([A-Za-z0-9._-]+)/SKILL\.md")
COMMAND = re.compile(r"<command-name>/([A-Za-z0-9:._-]+)</command-name>")
# Harness commands, not skills.
BUILTINS = {"add-dir", "agents", "clear", "compact", "config", "context", "cost", "doctor", "exit", "export",
            "help", "hooks", "ide", "init", "login", "logout", "mcp", "memory", "model", "permissions",
            "plugin", "plugins", "recap", "release-notes", "reload-plugins", "reload-skills", "resume",
            "rewind", "status", "statusline", "terminal-setup", "upgrade", "usage", "vim"}
DOLLAR = re.compile(r"(?<![\w$])\$([a-z][a-z0-9-]+(?::[a-z0-9-]+)?)")


def bare(name):
    """'pstack:swarm' and 'eli5:eli5' both count as the skill after the colon."""
    return name.split(":")[-1]


def when(line):
    ts = line.get("timestamp")
    try:
        return dt.datetime.fromisoformat(ts.replace("Z", "+00:00")) if ts else None
    except ValueError:
        return None


def claude_events():
    root = os.path.expanduser("~/.claude/projects")
    for path in glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True):
        authoring = os.path.relpath(path, root).split(os.sep)[0] == REPO_SLUG
        for raw in open(path, errors="ignore"):
            if "SKILL.md" not in raw and "command-name" not in raw and '"Skill"' not in raw:
                continue
            try:
                line = json.loads(raw)
            except ValueError:
                continue
            t = when(line)
            content = (line.get("message") or {}).get("content")
            if line.get("type") == "user" and isinstance(content, str):
                for name in COMMAND.findall(content):
                    yield "claude", "command", bare(name), t, path
            if line.get("type") != "assistant" or not isinstance(content, list):
                continue
            for part in content:
                if not isinstance(part, dict) or part.get("type") != "tool_use":
                    continue
                args = part.get("input") or {}
                if part.get("name") == "Skill" and args.get("skill"):
                    yield "claude", "model", bare(args["skill"]), t, path
                elif part.get("name") == "Read" and not authoring:
                    for name in SKILL_PATH.findall(args.get("file_path", "")):
                        yield "claude", "read", name, t, path


def codex_events():
    root = os.path.expanduser("~/.codex/sessions")
    for path in glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True):
        authoring = False
        for raw in open(path, errors="ignore"):
            try:
                line = json.loads(raw)
            except ValueError:
                continue
            payload = line.get("payload") or {}
            if line.get("type") == "session_meta":
                authoring = os.path.realpath(payload.get("cwd", "")) == REPO
                continue
            t = when(line)
            kind = payload.get("type")
            if line.get("type") == "event_msg" and kind == "user_message":
                for name in DOLLAR.findall(payload.get("message") or ""):
                    yield "codex", "command", bare(name), t, path
            elif kind in ("function_call", "custom_tool_call", "local_shell_call") and not authoring:
                text = json.dumps(payload.get("arguments") or payload.get("input") or payload.get("action") or "")
                for name in SKILL_PATH.findall(text):
                    yield "codex", "read", name, t, path


def repo_skills():
    """Local skills in skills/, plus upstream skills that sync-skills.sh linked from vendor/."""
    names = {n for n in os.listdir(SKILLS) if os.path.isfile(os.path.join(SKILLS, n, "SKILL.md"))}
    vendor = os.path.join(os.path.realpath(REPO), "vendor") + os.sep
    linked = os.path.expanduser("~/.claude/skills")
    if os.path.isdir(linked):
        for n in os.listdir(linked):
            target = os.path.realpath(os.path.join(linked, n))
            if target.startswith(vendor) and os.path.isfile(os.path.join(target, "SKILL.md")):
                names.add(n)
    return sorted(names)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--days", type=int, default=30, help="window in days (default 30)")
    ap.add_argument("--json", action="store_true", help="print JSON instead of a table")
    ap.add_argument("--survey", type=int, default=8, help="ignore reads in sessions that read more skills than this (default 8)")
    opts = ap.parse_args()

    since = dt.datetime.now(dt.timezone.utc) - dt.timedelta(days=opts.days)
    inventory = repo_skills()
    stats = collections.defaultdict(lambda: {"command": 0, "model": 0, "read": 0, "sessions": set(), "last": None, "agents": set()})

    events = [e for e in list(claude_events()) + list(codex_events()) if e[3] and e[3] >= since and e[2] not in BUILTINS]
    read_by_session = collections.defaultdict(set)
    for _, how, name, _, path in events:
        if how == "read":
            read_by_session[path].add(name)
    surveys = {p for p, names in read_by_session.items() if len(names) > opts.survey}
    events = [e for e in events if not (e[1] == "read" and e[4] in surveys)]

    for agent, how, name, t, path in events:
        s = stats[name]
        s[how] += 1
        s["sessions"].add(path)
        s["agents"].add(agent)
        s["last"] = max(s["last"], t) if s["last"] else t

    def row(name):
        s = stats.get(name)
        if not s:
            return {"skill": name, "command": 0, "model": 0, "read": 0, "sessions": 0, "agents": [], "last": None}
        return {"skill": name, "command": s["command"], "model": s["model"], "read": s["read"],
                "sessions": len(s["sessions"]), "agents": sorted(s["agents"]), "last": s["last"].date().isoformat()}

    used = sorted((row(n) for n in inventory if n in stats), key=lambda r: (-r["sessions"], r["skill"]))
    unused = [n for n in inventory if n not in stats]
    outside = sorted((row(n) for n in stats if n not in inventory), key=lambda r: -r["sessions"])

    if opts.json:
        json.dump({"days": opts.days, "used": used, "unused": unused, "not_in_skills_dir": outside}, sys.stdout, indent=2)
        print()
        return

    print(f"Skill use in the last {opts.days} days ({len(used)} of {len(inventory)} skills in this repo used)")
    print(f"Left out the reads of {len(surveys)} survey session(s).\n")
    print(f"{'skill':<34}{'sessions':>9}{'/cmd':>6}{'model':>7}{'read':>6}  {'last':<11} agents")
    for r in used:
        print(f"{r['skill']:<34}{r['sessions']:>9}{r['command']:>6}{r['model']:>7}{r['read']:>6}  {r['last']:<11} {','.join(r['agents'])}")
    print(f"\nNot used in {opts.days} days ({len(unused)}):")
    print("  " + ", ".join(unused))
    if outside:
        print("\nUsed, but not in this repo (plugins and built-ins):")
        print("  " + ", ".join(f"{r['skill']} ({r['sessions']})" for r in outside))


if __name__ == "__main__":
    main()
