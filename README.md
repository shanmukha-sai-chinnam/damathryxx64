# damathryxx64

Declarative NixOS-WSL configuration, ClamAV + Nether Ward security tooling, and Antigravity setup.

## Commands

| Task | Command | What it does |
|---|---|---|
| **Maintain** | `dots-maintain` | Pull, update `flake.lock`, validate, run tests, and dry-build (`--update`, `--switch`, `--clean`, `--all`) |
| **Validate** | `dots-validate` | Check `values.json`, `alejandra`, `statix`, `deadnix`, `nix flake check`, and `nether-ward` SAST |
| **Dry Run** | `dots-test-vm` | Dry-build NixOS and print `nvd diff` against `/run/current-system` |
| **Switch** | `dots-switch` | Apply live NixOS config (`nh os switch`) after user confirmation |
| **Config Query** | `dots-val <key>` | Read a key from [`values.json`](values.json) |
| **Antigravity** | `agy` / `agy2` | Antigravity CLI in WSL / Antigravity app on Windows |
| **Blood / bnix** | `bnix-dev` / `blood` | Run `bloody-nix` checks/tests with Blood toolchains |
| **Sync Skills** | `refresh-skills` | Sync skills into `~/.gemini/config/skills/` |
