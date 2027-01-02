---
name: nix-flake-management
description: Use when creating, updating, auditing, or refactoring Nix flakes, inputs, overlays, devShells, or package outputs.
---

# Nix Flake Management

1. **Deduplicate `nixpkgs` with `follows`**:
   ```nix
   inputs.my-dep = {
     url = "github:user/repo";
     inputs.nixpkgs.follows = "nixpkgs";
   };
   ```
2. **Targeted vs full updates**:
   - Single input: `nix flake lock --update-input <input-name>`
   - Full system update: `dots-maintain --update`
3. **Verify**: Run `nix flake metadata` and `nix flake check --impure` after editing `flake.nix` or `flake.lock`.
4. **Purity**: Avoid reading host paths like `/etc` or `~` inside flake evaluation unless isolated in runtime scripts or `values.json`.
