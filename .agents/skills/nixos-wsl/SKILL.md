---
name: nixos-wsl
description: Work on NixOS, WSL configuration, Nix flakes, modules, and packages in damathryxx64.
---

# NixOS-WSL Guide

## Module Map

| Area | Path | Covers |
|---|---|---|
| Flake & host | `flake.nix`, `modules/configuration.nix` | Upstream `nixos-wsl` input, flake outputs, host modules |
| System | `modules/system/default.nix`, `resilience.nix` | WSL2 boot timeout, `.wslconfig` sync, Docker socket watcher, zram, Nix/`nh` |
| Environment | `modules/environment/default.nix`, `blood.nix`, `task-runners.nix` | Bash, `direnv`, `dots-*` runners, `rg`/`fd`/`jq`/`gh`, `python3`/`nodejs`/`uv`/`nixd`, Blood/`bnix` |
| AI | `modules/ai/default.nix`, `skills.nix`, `mcp.nix`, `nether-ward.nix` | `agy`, skill sync, MCP servers (`nixos`, `github`, `git`, `filesystem`), Nether Ward |
| Security | `modules/security/clamav.nix` | ClamAV real-time file watcher |

## Checks & Rules

- Run `dots-validate` before committing (or `nix fmt -- .`, `statix check .`, `deadnix .`, `nix flake check --impure`).
- Run `dots-test-vm` for dry-build + `nvd diff` without switching live.
- **Never** run `dots-switch`, `nixos-rebuild switch`, or `nh os switch` without explicit user approval.
- Store machine paths and identities in `values.json`, never hardcoded in modules.
