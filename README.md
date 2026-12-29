# damathryxx64

Unified declarative NixOS-WSL monorepo, in-tree AI agent skills hub, and real-time security sentinels.

All architecture documentation, system topology diagrams, module specifications, and agent skills are published at the **[Documentation Hub](https://shanmukha-sai-chinnam.github.io/damathryxx64/)** (source: [`docs/index.html`](docs/index.html)).

## Quick Reference Commands

All commands run inside NixOS-WSL:

| Task | Command | Purpose |
|---|---|---|
| **Validate** | `dots-validate` | 6-stage check: Schema, Alejandra format, Statix, Deadnix, Flake check, and Nether Ward SAST |
| **Dry Run** | `dots-test-vm` | Ephemeral dry build, nvd package version diff, systemd unit verification |
| **Build** | `dots-build` | Dry-build system derivation with closure diff (`nh os build`) |
| **Switch** | `dots-switch` | Apply live configuration (`nh os switch`) — requires explicit user approval |
| **Maintain** | `dots-maintain` | Full update/validate/test/nvd-diff pipeline (`--update`, `--switch`, `--clean`, `--all`) |
| **Upgrade** | `dots-upgrade` | Alias for `dots-maintain --update --switch` |
| **Format** | `dots-fmt` | Format all Nix expressions with Alejandra (`nix fmt -- .`) |
| **Lint** | `dots-lint` | Run Statix anti-pattern check and Deadnix dead code scan |
| **Query** | `dots-val <key>` | Query key from [`values.json`](values.json) (e.g. `dots-val identity.username`) |
| **AI Agent** | `agy` / `agy2` | Launch Antigravity CLI in NixOS or Antigravity 2.0 on Windows host |
| **Blood / bnix** | `bnix-dev` / `blood` | Run `bloody-nix` checks/tests in its flake devShell with Blood shims and `lld` |
| **Skills Sync** | `refresh-skills` | Synchronize in-tree declarative skills to `~/.gemini/config/skills` |
| **Clipboard** | `cb` | Bidirectional clipboard bridge: pipe to copy (`cat file \| cb`), bare to paste |

Detailed technical specifications, component guides, and configuration references reside in the [Interactive Dashboard](https://shanmukha-sai-chinnam.github.io/damathryxx64/).
