#!/usr/bin/env python3
"""PreToolUse hook for damathryxx64:
- Requests confirmation before live NixOS system switches or destructive git history commands.
- Blocks --no-verify on git commit/push to preserve Alejandra/Statix/Deadnix gates.
"""
import json
import re
import sys


def emit(obj):
    sys.stdout.write(json.dumps(obj))


def main():
    try:
        payload = json.load(sys.stdin)
    except Exception:
        emit({"decision": "allow"})
        return

    tool_call = payload.get("toolCall") or {}
    if tool_call.get("name") != "run_command":
        emit({"decision": "allow"})
        return

    cmd = str((tool_call.get("args") or {}).get("CommandLine") or "")

    if re.search(r"\bgit\s+(commit|push)\b[^\n;|&]*\s--no-verify\b", cmd):
        emit({
            "decision": "deny",
            "reason": "Pre-commit quality gates (Alejandra, Statix, Deadnix) must not be bypassed with --no-verify.",
        })
        return

    ask_rules = [
        (
            r"\b(nixos-rebuild\s+switch|nh\s+os\s+switch|dots-switch|dots-upgrade|dots-workspace-sync)\b"
            r"|\bdots-maintain\b[^\n;|&]*\s(--switch|--all)\b",
            "System switch commands mutate the live NixOS generation and require explicit user authorization per AGENTS.md.",
        ),
        (
            r"\bgit\s+push\b[^\n;|&]*\s(--force|--force-with-lease|-f)\b",
            "Force-push rewrites remote git history and requires explicit confirmation.",
        ),
        (
            r"\bgit\s+reset\s+--hard\b",
            "git reset --hard discards uncommitted local changes.",
        ),
    ]
    for pattern, reason in ask_rules:
        if re.search(pattern, cmd):
            emit({"decision": "ask", "reason": reason})
            return

    emit({"decision": "allow"})


if __name__ == "__main__":
    main()
