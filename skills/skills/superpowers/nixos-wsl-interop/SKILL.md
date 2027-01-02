---
name: nixos-wsl-interop
description: Runbook for managing NixOS inside WSL 2. Covers Linux/Windows filesystem boundaries, systemd, memory reclamation, mirrored networking, and WSL configuration.
---

# NixOS-WSL Rules

## 1. Keep Code on Linux ext4

- Keep all repositories, flakes, and builds under `/home/damathryxx64/` (Linux ext4).
- Avoid `/mnt/c/` for builds or git repos (9P overhead, broken inotify watchers, slow git status).

## 2. Config Ownership

- **Windows host (`%USERPROFILE%\.wslconfig`)**: VM limits (`memory=16GB`, `processors=8`, `networkingMode=mirrored`, `dnsTunneling=true`, `autoMemoryReclaim=gradual`), synced by `modules/system/default.nix`.
- **NixOS WSL (`modules/system/default.nix`)**: Boot `systemd = true`, `initTimeout = 60000`, Docker Desktop socket watcher, and zram swap (`modules/system/resilience.nix`).

## 3. Memory & VHDX Compaction

```bash
sudo sh -c 'echo 3 > /proc/sys/vm/drop_caches'
```

On Windows PowerShell when reclaiming disk space after large cleanups:

```powershell
wsl --manage NixOS --compact
```

## 4. Mirrored Networking & Systemd

- With `networkingMode=mirrored`, services bound to `127.0.0.1` or `0.0.0.0` in NixOS are reachable on Windows `localhost:<port>`.
- Inspect services: `systemctl --failed` and `systemctl --user status agent-skills-sync.service`.
