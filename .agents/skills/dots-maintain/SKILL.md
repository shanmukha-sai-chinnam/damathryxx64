---
name: dots-maintain
description: Maintenance workflow for damathryxx64 — pull, update flake inputs, validate, test, dry-build with nvd diff, optionally switch NixOS, clean non-Blood store paths, and push.
---

# `dots-maintain` Workflow

1. **Pre-flight**: Check `git status -sb` and keep `~/.blood` and `~/.cache/blood` untouched.
2. **Update & Test**: Run `dots-maintain --pull --update` (`flake.lock` update, `alejandra`, 6-stage `dots-validate`, `clamav-scanner` & `.agents/tests/test_hooks.py` tests, and `dots-test-vm` dry-build + `nvd diff`). Fix any breakages in `modules/` or `pkgs/`.
3. **Confirm Live Switch**: Show `flake.lock` changes and `nvd diff`, then ask before running `dots-maintain --switch --clean` unless already authorized.
4. **Commit & Push**: Verify `systemctl --failed` and `systemctl --user --failed` report zero failed units, commit, and push to `origin/trunk`.
