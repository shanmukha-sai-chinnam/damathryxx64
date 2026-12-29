---
name: dots-maintain
description: Full maintenance workflow for damathryxx64 — pull, update flake inputs and tooling, run 6-stage validation and package tests, dry-build with nvd diff, optionally switch NixOS, clean non-Blood store paths, and push with CI verification. Invoke with /dots-maintain.
---

# `dots-maintain` End-to-End Maintenance Workflow

Run this workflow to update, validate, test, dry-build, and (when explicitly authorized) switch and push `damathryxx64`.

## Modes

1. **Automated CLI (no AI loop needed)**:
   - Safe update + full validation + tests + dry-build (`nvd diff`): `dots-maintain --update`
   - Full live cycle (requires explicit user approval for `--switch` / `--clean`): `dots-maintain --all`
2. **Parallel Multi-Agent Workflow (App / CLI)**:
   - Execute `.agents/workflows/dots_maintain.py` via `run_workflow` (or `/run-workflow Run .agents/workflows/dots_maintain.py`) when you want `dots-maintainer`, `nix-auditor`, and parallel test runners with structured diagnostics.
3. **Interactive Maintainer Agent**:
   - Switch to `dots-maintainer` in `/agents` when nixpkgs updates cause build or lint breakages that require code fixes before switching.

## Execution Protocol

1. **Pre-flight**:
   - Run `git status -sb` inside the `damathryxx64` repository. Confirm Blood toolchains/caches (`~/.blood`, `~/.cache/blood`) remain untouched.
2. **Update & Fix**:
   - Run `dots-maintain --update` (updates `flake.lock`, formats Nix files, runs 6-stage `dots-validate`, executes `antigravity-superpowers`, `clamav-scanner`, `mcp-server-typesafe`, and `.agents/tests/test_hooks.py` tests, and runs `dots-test-vm`).
   - If a flake update introduces deprecation, lint, or test failures, fix them in `modules/` or `pkgs/` and re-run `dots-validate`.
3. **Confirm Before Mutating Live System**:
   - Present the `flake.lock` summary and `nvd diff`.
   - Ask explicit confirmation before running `dots-maintain --switch` (or `dots-maintain --switch --clean`), unless already authorized in the current request.
4. **Activate, Verify & Push**:
   - After `dots-switch`, verify `systemctl --failed` and `systemctl --user --failed` report zero failed units.
   - Stage changes, commit cleanly, push to `origin/trunk`, and verify remote `CI Quality Gates` and `Deploy Documentation to GitHub Pages` with `gh run watch`.
