# NixOS-WSL Repository Guide

## Environment

- Run all commands, builds, formatters, and git operations inside NixOS-WSL (`/home/damathryxx64/`).
- Do not modify the Windows host unless WSL interop specifically requires it.

## Layout

- `flake.nix` & `values.json` (`lib/values.nix`): Upstream `nixos-wsl` / `nixpkgs` / `nether-ward` inputs, NixOS output, and shared config (`dots-val <key>`).
- `modules/configuration.nix`: Imports `modules/system/`, `modules/environment/`, `modules/ai/`, and `modules/security/clamav.nix`.
- `modules/system/`: WSL2 boot timeout (`60000` ms), Windows `.wslconfig` sync, Docker Desktop socket permissions, `nh`, zram swap, and Nix settings.
- `modules/environment/`: Bash, `direnv`, `dots-*` runners (`dots-val`, `dots-validate`, `dots-maintain`, `dots-switch`, `dots-test-vm`), `rg`/`fd`/`jq`/`gh`, runtimes (`python3`, `nodejs`, `uv`, `nixd`), `cb`, and Blood/`bnix` helpers.
- `modules/ai/`: Antigravity CLI (`agy`), skill sync (`skills.nix`), `nether-ward.nix`, and MCP servers (`mcp.nix`: `nixos`, `github`, `git`, `filesystem`).
- `modules/security/clamav.nix` & `pkgs/clamav-scanner/`: ClamAV real-time file watcher.
- `skills/` & `.agents/`: `nixos-wsl-interop`, `dots-maintain`, `nixos-wsl`, and lifecycle hooks (`hooks.json`).

## Rules

1. **Declarative only**: Put packages, services, and config in `modules/` and `values.json` — avoid hardcoded `/home/...` paths or manual installs.
2. **Validate before commit**: Run `dots-validate` (and `nix fmt -- .`); never pass `--no-verify` on commit/push.
3. **Switch policy**: Never run `dots-switch`, `nixos-rebuild switch`, `nh os switch`, or `dots-maintain --switch/--all` unless the user explicitly asks to switch the live system.
4. **Confirmation**: Proceed without asking for reversible edits/checks; confirm only before live switches, deletions, or pushing externally. Don't re-ask once authorized in the session.
