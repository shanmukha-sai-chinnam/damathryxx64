#!/usr/bin/env python3
"""Contract self-test for .agents/hooks/*.py and .agents/hooks.json."""
import json
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
HOOKS = ROOT / ".agents" / "hooks"


def run_hook(name: str, payload: dict) -> dict:
    proc = subprocess.run(
        [sys.executable, "-B", str(HOOKS / name)],
        input=json.dumps(payload),
        text=True,
        capture_output=True,
        check=True,
        cwd=str(ROOT / ".agents"),
    )
    return json.loads(proc.stdout)


def cmd_payload(cmd: str) -> dict:
    return {"toolCall": {"name": "run_command", "args": {"CommandLine": cmd}}}


def main() -> None:
    assert run_hook("safety_gate.py", cmd_payload("dots-switch")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("dots-maintain --switch")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("dots-maintain --all")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("dots-maintain --update")).get("decision") == "allow"
    assert run_hook("safety_gate.py", cmd_payload("sudo nixos-rebuild switch")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("git push --force origin trunk")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("git commit --no-verify -m test")).get("decision") == "deny"
    assert run_hook("safety_gate.py", cmd_payload("dots-validate")).get("decision") == "allow"
    assert run_hook("safety_gate.py", {"toolCall": {"name": "read_file", "args": {}}}).get("decision") == "allow"

    ctx = run_hook("session_context.py", {"workspacePaths": [str(ROOT)]})
    assert "injectSteps" in ctx and ctx["injectSteps"]
    assert "damathryxx64 context:" in ctx["injectSteps"][0]["systemMessage"]["systemMessage"]

    assert run_hook("stop_gate.py", {"continuationActive": True, "fullyIdle": True, "terminationReason": "NO_TOOL_CALL"}) == {}
    assert run_hook("stop_gate.py", {"continuationActive": False, "fullyIdle": False, "terminationReason": "NO_TOOL_CALL"}) == {}

    with tempfile.TemporaryDirectory(prefix="dots-hook-test-") as td:
        subprocess.check_call(["git", "init"], cwd=td, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        (pathlib.Path(td) / "bad.nix").write_text("{   a=1;   }\n", encoding="utf-8")
        res = run_hook(
            "stop_gate.py",
            {"continuationActive": False, "fullyIdle": True, "terminationReason": "NO_TOOL_CALL", "workspacePaths": [td]},
        )
        assert res.get("decision") == "continue"

        (pathlib.Path(td) / "bad.nix").write_text("{a = 1;}\n", encoding="utf-8")
        res_clean = run_hook(
            "stop_gate.py",
            {"continuationActive": False, "fullyIdle": True, "terminationReason": "NO_TOOL_CALL", "workspacePaths": [td]},
        )
        assert res_clean == {}

    cfg = json.loads((ROOT / ".agents" / "hooks.json").read_text(encoding="utf-8"))
    for _, entry in cfg.items():
        for ev in ("PreToolUse", "PostToolUse"):
            if ev in entry:
                assert isinstance(entry[ev], list) and entry[ev]
                for grp in entry[ev]:
                    assert "matcher" in grp and isinstance(grp.get("hooks"), list)
        for ev in ("SessionStart", "PreInvocation", "PostInvocation", "Stop"):
            if ev in entry:
                assert isinstance(entry[ev], list) and entry[ev]
                for h in entry[ev]:
                    assert "command" in h and "hooks" not in h

    print("ok: hook contract tests passed")


if __name__ == "__main__":
    main()
