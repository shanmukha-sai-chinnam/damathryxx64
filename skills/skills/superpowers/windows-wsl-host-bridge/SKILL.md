---
name: windows-wsl-host-bridge
description: Interoperability between NixOS-WSL and the Windows host without polluting Windows. Covers wslpath, clipboard bridging, browser launch, and Antigravity server cleanup.
---

# Windows-WSL Bridge

All builds, compilers, git commands, and edits stay in NixOS-WSL. Only cross to Windows for host browser launches, clipboard sync, or `wslpath` conversion.

## Path Translation

```bash
wslpath -w /home/damathryxx64/repositories/damathryxx64
wslpath -u 'C:\Users\shanm\.config'
```

## Clipboard (`cb`)

`cb` is defined in `modules/environment/default.nix`:

```bash
printf '%s' "$TEXT" | cb   # copy to Windows clipboard
cb                         # paste from Windows clipboard
```

## Open URL in Windows Browser

```bash
/mnt/c/WINDOWS/system32/rundll32.exe url.dll,FileProtocolHandler "http://localhost:5173"
```

## Antigravity Remote Server

- Server binaries live under `~/.antigravity-server/bin/` (keep the running version intact).
- Clean stale sockets only if hung: `rm -f /tmp/antigravity-remote-cli-*.sock`.
