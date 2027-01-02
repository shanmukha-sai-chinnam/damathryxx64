---
name: nixos-system-rebuild
description: Use when modifying NixOS configurations, testing system modules, or executing system switches. Enforces pre-flight checks, 6-stage validation pipeline, generation diffing, and rollback.
---

# NixOS System Rebuild

Build and diff before switching live NixOS.

## 1. Pre-flight

Flakes only see Git-tracked files. Check state and stage any new files before evaluating:

```bash
git status -sb
git add -N <new-file>
```

## 2. Validate (`dots-validate`)

Run the 6-stage validation suite (`values.json`, Alejandra, Statix, Deadnix, `nix flake check --impure`, Nether Ward SAST):

```bash
dots-validate
```

## 3. Dry-Build & Closure Diff

```bash
dots-test-vm
```

This builds the toplevel derivation without switching and prints `nvd diff /run/current-system ./result`.

## 4. Switch & Health Check (Explicit Approval Required)

```bash
dots-switch
systemctl --failed --no-legend
systemctl --user --failed --no-legend
refresh-skills
```

## 5. Rollback

```bash
sudo nixos-rebuild switch --rollback
journalctl -xe --no-pager -n 100
```
