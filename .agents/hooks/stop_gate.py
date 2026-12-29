#!/usr/bin/env python3
"""Stop hook for damathryxx64: verifies formatting and dead code when uncommitted .nix files remain."""
import json
import os
import subprocess
import sys


def main():
    try:
        payload = json.load(sys.stdin)
    except Exception:
        sys.stdout.write("{}")
        return

    if payload.get("continuationActive"):
        sys.stdout.write("{}")
        return
    if payload.get("fullyIdle") is False:
        sys.stdout.write("{}")
        return
    if payload.get("terminationReason") != "NO_TOOL_CALL":
        sys.stdout.write("{}")
        return

    paths = payload.get("workspacePaths") or []
    root = paths[0] if paths else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

    try:
        st = subprocess.check_output(
            ["git", "status", "--porcelain"],
            cwd=root,
            text=True,
            stderr=subprocess.DEVNULL,
            timeout=3,
        ).strip()
    except Exception:
        sys.stdout.write("{}")
        return

    nix_dirty = [line for line in st.splitlines() if line.strip().endswith(".nix")]
    if not nix_dirty:
        sys.stdout.write("{}")
        return

    checks = [
        (["alejandra", "-c", "."], "Alejandra format check failed (`nix fmt -- .`)"),
        (["deadnix", "--fail", "."], "Deadnix detected unused Nix code"),
    ]
    for argv, label in checks:
        try:
            res = subprocess.run(argv, cwd=root, capture_output=True, text=True, timeout=4)
        except Exception:
            continue
        if res.returncode != 0:
            detail = (res.stderr or res.stdout).strip().replace("\n", " | ")[:300]
            sys.stdout.write(json.dumps({
                "decision": "continue",
                "reason": f"damathryxx64 stop gate failed ({label}): {detail}",
            }))
            return

    sys.stdout.write("{}")


if __name__ == "__main__":
    main()
