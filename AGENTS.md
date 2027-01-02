# NixOS-WSL Repository Guide

## Environment

- Run all commands, builds, formatters, and git operations inside NixOS-WSL (`/home/damathryxx64/`).
- Do not modify the Windows host unless WSL interop specifically requires it.

## Layout

- `flake.nix` & `values.json` (`lib/values.nix`): Upstream `nixos-wsl` / `nixpkgs` flake inputs, NixOS output, and shared config (`dots-val <key>`).
- `modules/configuration.nix`: Imports `modules/system/`, `modules/environment/`, `modules/ai/`, and `modules/security/`.
- `modules/system/`: WSL2 boot timeout (`60000` ms), Windows `.wslconfig` sync, fonts, Docker Desktop socket permissions, `nh`, zram swap, and Nix settings.
- `modules/environment/`: Minimal Zsh/Bash, `direnv`, `dots-*` runners (`dots-val`, `dots-validate`, `dots-maintain`, `dots-switch`, `dots-test-vm`), `rg`/`fd`/`jq`/`gh`, compilers (`python3`, `nodejs`, `uv`, `gcc`, `clang`, `cmake`, `nixd`), and Blood/`bnix` helpers.
- `modules/ai/`: Antigravity (`agy`/`agy2`), skills sync (`skills.nix`), `nether-ward.nix`, and MCP servers (`mcp.nix`: `nixos`, `github`, `git`, `filesystem`, `fetch`, `sequential-thinking`, `typesafe`).
- `modules/security/`: Sudo/firewall config and `clamav-sentinel` file watcher (`clamav.nix`).
- `pkgs/`: `clamav-sentinel` and `mcp-server-typesafe`.
- `skills/` & `.agents/`: Skills, custom agents (`nix-auditor.md`, `dots-maintainer.md`), hooks (`hooks.json`), and maintenance workflow (`workflows/dots_maintain.py`).

## Jev (`typesafe`) Consultation

- When choosing among valid approaches or reviewing high-impact edits, you may consult `typesafe_choice` / `typesafe_noul` / `typesafe_score`; if quota-limited or offline, fall back directly to normal reasoning.

## Rules

1. **Declarative only**: Put packages, services, and config in `modules/` and `values.json` — avoid hardcoded `/home/...` paths or manual system installs.
2. **Validate before commit**: Run `dots-validate` (and `nix fmt -- .`); never pass `--no-verify` on commit/push.
3. **Switch policy**: Never run `dots-switch`, `nixos-rebuild switch`, `nh os switch`, or `dots-maintain --switch/--all` unless the user explicitly asks to switch the live system. (`dots-validate` and `dots-test-vm` do not switch.)
4. **Confirmation**: Proceed without asking for reversible edits/checks; confirm only before live switches, deletions, or pushing externally. Don't re-ask once authorized in the session.
