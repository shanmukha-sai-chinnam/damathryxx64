---
name: nixos-wsl
description: >-
  Work on NixOS, WSL configuration, Nix flakes, modular system configurations, package definitions, and declarative dots management.
  Use this skill when modifying system modules, updating flakes, or building NixOS.
---

# NixOS-WSL & DevOps Skill

This skill guides the agent through modifying, validating, building, and maintaining this declarative NixOS-WSL repository.

## Module Map

When adding packages or changing configuration, target the owning module:

| Domain | File Path | Notes |
| :--- | :--- | :--- |
| **System Orchestration** | `flake.nix`, `modules/configuration.nix` | Imports and host settings (`nixos-wsl`) |
| **Core System & Hardware** | `modules/system/default.nix` | WSL2 boot timeout, zram swap, fonts, Docker integration, Nix store maintenance |
| **Interactive Environment** | `modules/environment/default.nix` | Zsh, CLI utilities, compilers, language runtimes, task runners, completions |
| **AI & Agent Integration** | `modules/ai/default.nix` | Antigravity CLI, Gemini CLI, `superpowers.nix`, `skills.nix`, `mcp.nix` |
| **Security & Sentinel** | `modules/security/default.nix` | ClamAV real-time inotify sentinel (`clamav.nix`), sudo rules, firewall |

---

## Standard Workflows & Runbooks

### 1. Code Quality & Linting Pipeline

Run the static linter, dead code cleaner, and formatter:

```sh
# Format all Nix expressions
nix fmt -- .

# Static analysis linter
statix check .

# Automatically fix statix suggestions
statix fix .

# Scan for dead/unused code
deadnix .
```

### 2. Flake Validation

Verify the entire flake structure and checks:

```sh
nix flake check --impure
```

> [!NOTE]
> `--impure` is required because `nixpkgs` is imported with `config.allowUnfree = true` (to accommodate packages like Terraform, Antigravity, and unfree utilities).

### 3. Fast Interactive Build & Switch (`nh`)

`nh` is pre-configured with this repository as the default flake:

```sh
# Build without activating (with colored NOM progress and diff)
nh os build

# Test configuration for current session only
nh os test

# Apply and switch configuration (only when explicitly requested)
nh os switch

# Clean older generations
nh clean all
```

> [!CAUTION]
> **NEVER** run `nixos-rebuild switch` or `nh os switch` automatically. Only perform a system switch if the user explicitly instructs you to apply the live configuration.

### 4. Discovery & Packaging Development

```sh
# Search packages with nh
nh search <query>

# Generate a fetcher expression with precomputed hash
nurl https://github.com/owner/repo

# Automatically update a package version and hashes in nixpkgs
nix-update <pkg>
```

### 5. Developer Tools & Task Runners

Run `help-nix` or use `dots-maintain` for the full validation, test, and rebuild workflow.

| Command | Purpose |
| :--- | :--- |
| `dots-validate` | Full validation pipeline: format check, Statix/Deadnix linter, Flake check |
| `dots-fmt` | Format code with Alejandra |
| `dots-lint` | Lint anti-patterns and dead code |
| `dots-build` | Dry-build system toplevel derivation without switching |
| `dots-switch` | Safely validate and switch live NixOS configuration |
| `dots-upgrade` | Update flake inputs, validate, and switch |
| `dots-clean` | Clean old generations and optimize Nix store |
