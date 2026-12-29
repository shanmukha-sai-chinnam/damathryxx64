#!/usr/bin/env python3
"""SessionStart hook for damathryxx64: injects live NixOS generation, git state, and values.json context."""
import json
import os
import subprocess
import sys


def sh(cmd, cwd, timeout=3):
    try:
        return subprocess.check_output(
            cmd, shell=True, cwd=cwd, text=True, stderr=subprocess.DEVNULL, timeout=timeout
        ).strip()
    except Exception:
        return ""


def main():
    try:
        payload = json.load(sys.stdin)
    except Exception:
        sys.stdout.write("{}")
        return

    paths = payload.get("workspacePaths") or []
    root = paths[0] if paths else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

    head = sh("git rev-parse --short HEAD", root) or "unknown"
    dirty = "dirty" if sh("git status --porcelain", root) else "clean"
    nixos_ver = sh("nixos-version", root) or "unknown"
    nix_ver = sh("nix --version", root) or "nix unavailable"

    bnix_repo = ""
    values_path = os.path.join(root, "values.json")
    if os.path.isfile(values_path):
        try:
            with open(values_path, encoding="utf-8") as f:
                vals = json.load(f)
            bnix_repo = (vals.get("paths") or {}).get("bnix_repo", "")
        except Exception:
            pass

    msg = (
        f"damathryxx64 context: HEAD={head} ({dirty}), nixos={nixos_ver}, {nix_ver}, "
        f"bnix_repo={bnix_repo or 'unset'}. "
        "Validate edits with `dots-validate` and dry-run with `dots-test-vm` (never run `dots-switch` without user request)."
    )
    sys.stdout.write(json.dumps({
        "injectSteps": [
            {"systemMessage": {"systemMessage": msg}}
        ]
    }))


if __name__ == "__main__":
    main()
