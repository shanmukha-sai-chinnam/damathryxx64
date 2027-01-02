---
name: nixos-wsl
description: >-
  Work on NixOS, WSL configuration, Nix flakes, modular system configurations, package definitions, and declarative dots management.
  Use this skill when modifying system modules, updating flakes, or building NixOS.
---

# NixOS-WSL Guide

Use this guide when editing NixOS modules, flakes, or packages in `damathryxx64`.

## Module Map

| Area | Path | Covers |
|---|---|---|
| Flake & host | `flake.nix`, `modules/configuration.nix` | Flake outputs and module imports |
| System | `modules/system/default.nix`, `resilience.nix` | WSL2 boot timeout, `.wslconfig`, fonts, Docker socket watcher, zram, Nix/`nh` |
| Environment | `modules/environment/default.nix`, `blood.nix`, `task-runners.nix` | Minimal Zsh/Bash, `direnv`, `dots-*` runners, compilers, Blood/`bnix` |
| AI | `modules/ai/default.nix`, `skills.nix`, `mcp.nix`, `nether-ward.nix`, `superpowers.nix` | `agy`/`agy2`, skill/agent sync, MCP servers, Nether Ward |
| Security | `modules/security/default.nix`, `clamav.nix` | Firewall, sudo rule, ClamAV file watcher |

## Checks & Builds

```sh
dots-validate                  # values.json, alejandra, statix, deadnix, nix flake check, SAST
dots-test-vm                   # dry-build + nvd diff (no live switch)
dots-maintain --pull --update  # pull, update flake.lock, validate, test, dry-build
```

Individual checks: `nix fmt -- .`, `statix check .`, `deadnix .`, `nix flake check --impure` (`--impure` needed for `allowUnfree = true`), `nh search <query>`.

**Never** run `dots-switch`, `nixos-rebuild switch`, or `nh os switch` without explicit user approval.
