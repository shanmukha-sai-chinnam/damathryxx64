"""Reusable Antigravity Dynamic Workflow for maintaining damathryxx64.

Run via:
  /run-workflow Run .agents/workflows/dots_maintain.py
Optional Args:
  {"update_flake": true, "pull": false}
"""


async def run(scope):
    do_pull = bool(args.get("pull", False))
    do_update = bool(args.get("update_flake", True))

    phase("Preflight & Update")
    update_prompt = (
        "Inspect git status in the damathryxx64 repository. "
        + ("Pull cleanly if tracking origin/trunk. " if do_pull else "")
        + (
            "Run `nix flake update` and `nix fmt -- .`, then report changed inputs and git diff --stat. "
            if do_update
            else "Do not update flake.lock; report current git status and flake input summary. "
        )
        + "Do NOT run dots-switch or modify ~/.blood or ~/.cache/blood."
    )
    preflight = await scope.agent(
        update_prompt,
        schema={"type": "string"},
        role="Flake Maintainer",
        type_name="dots-maintainer",
    )
    log("Preflight:", preflight)

    phase("Parallel Validate & Test")

    async def audit_nix():
        return await scope.agent(
            "Run `dots-validate` and `dots-test-vm` in damathryxx64 (no live switch). "
            "Return exact pass/fail status, any linter/SAST findings, and the nvd closure diff summary.",
            schema={"type": "string"},
            role="Nix & SAST Auditor",
            type_name="nix-auditor",
        )

    async def run_tests():
        return await scope.agent(
            "Run the repository test suites in damathryxx64: "
            "`(cd pkgs/antigravity-superpowers && node --test tests/*.mjs && node scripts/check-pack.mjs)`, "
            "`node pkgs/antigravity-superpowers/bin/antigravity-superpowers.js check .`, "
            "`python3 -m unittest discover -s pkgs/clamav-scanner/tests -p 'test_*.py'`, "
            "`python3 -m unittest discover -s pkgs/mcp-server-typesafe -p 'test_*.py'`, and "
            "`nix shell --inputs-from . nixpkgs#alejandra nixpkgs#deadnix -c python3 -B .agents/tests/test_hooks.py`. "
            "Return exact observed test counts and exit results.",
            schema={"type": "string"},
            role="Repo Test Verifier",
            type_name="self",
            model="flash",
        )

    nix_report, test_report = await parallel([audit_nix, run_tests], lambda fn: fn())
    log("Nix Audit:", nix_report)
    log("Test Suite:", test_report)

    phase("Summary")
    log("Tokens used:", tokens_used(scope).get("total_tokens", 0))
    return {
        "preflight": preflight,
        "nix_audit": nix_report,
        "test_suite": test_report,
        "ready_for_switch": "Confirm with user before running `dots-maintain --switch` and pushing.",
    }


try:
    result = await with_budget(run, max_tokens=300_000, max_agents=4, max_seconds=600)
    print(result)
except BudgetExceeded as exc:
    log("Maintenance workflow stopped by budget:", exc)
