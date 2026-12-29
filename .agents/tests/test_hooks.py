#!/usr/bin/env python3
"""Contract self-test for .agents/hooks/*.py."""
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
    # 1. safety_gate.py asks on live switch / force push, denies --no-verify, allows validation.
    assert run_hook("safety_gate.py", cmd_payload("dots-switch")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("dots-maintain --switch")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("dots-maintain --all")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("dots-maintain --update")).get("decision") == "allow"
    assert run_hook("safety_gate.py", cmd_payload("sudo nixos-rebuild switch")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("git push --force origin trunk")).get("decision") == "ask"
    assert run_hook("safety_gate.py", cmd_payload("git commit --no-verify -m test")).get("decision") == "deny"
    assert run_hook("safety_gate.py", cmd_payload("dots-validate")).get("decision") == "allow"
    assert run_hook("safety_gate.py", {"toolCall": {"name": "read_file", "args": {}}}).get("decision") == "allow"

    # 2. session_context.py returns valid systemMessage payload.
    ctx = run_hook("session_context.py", {"workspacePaths": [str(ROOT)]})
    assert "injectSteps" in ctx and ctx["injectSteps"]
    assert "damathryxx64 context:" in ctx["injectSteps"][0]["systemMessage"]["systemMessage"]

    # 3. stop_gate.py respects continuationActive/fullyIdle and catches unformatted .nix edits.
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

    # 4. Validate native hooks.json schema and relative hook commands.
    for hooks_file in [
        ROOT / ".agents" / "hooks.json",
        ROOT / "pkgs" / "antigravity-superpowers" / "templates" / ".agents" / "hooks.json",
    ]:
        cfg = json.loads(hooks_file.read_text(encoding="utf-8"))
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

    # 5. Validate custom subagent definitions against Antigravity frontmatter contract.
    valid_tools = {
        "read_file", "write_file", "edit_file", "run_command", "manage_task",
        "schedule", "search_web", "ask_question", "invoke_subagent",
        "define_subagent", "send_message", "manage_subagents", "call_mcp_tool",
        "list_resources", "read_resource",
    }
    agent_files = list((ROOT / ".agents" / "agents").glob("*.md")) + list(
        (ROOT / "pkgs" / "antigravity-superpowers" / "templates" / ".agents" / "agents").glob("*.md")
    )
    assert agent_files
    for af in agent_files:
        text = af.read_text(encoding="utf-8")
        assert text.startswith("---\n")
        fm = text.split("\n---\n", 1)[0]
        assert "name:" in fm and "description:" in fm
        for line in fm.splitlines():
            s = line.strip()
            if s.startswith("- //"):
                assert (ROOT / s[4:].strip()).exists(), f"Missing skill path {s} in {af}"
            elif s.startswith("- ") and "tools:" in fm.split(s, 1)[0] and "skills:" not in fm.split(s, 1)[0].split("tools:", 1)[1]:
                tool_name = s[2:].strip()
                assert tool_name in valid_tools, f"Invalid Antigravity tool '{tool_name}' in {af}"

    # 6. Validate dynamic workflow Python syntax (top-level await supported).
    wf = ROOT / ".agents" / "workflows" / "dots_maintain.py"
    assert wf.exists(), f"Missing workflow script: {wf}"
    compile(wf.read_text(encoding="utf-8"), str(wf), "exec", flags=0x2000)

    print("ok: hook, subagent, and workflow contract tests passed")


if __name__ == "__main__":
    main()
