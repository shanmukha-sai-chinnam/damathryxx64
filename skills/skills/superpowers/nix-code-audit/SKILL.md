---
name: nix-code-audit
description: Use before committing Nix code or when auditing NixOS modules for formatting, dead declarations, and code quality.
---

# Nix Code Audit

Run static checks before committing Nix changes:

```bash
nix fmt -- .
statix check .
deadnix .
```

## Common Fixes

1. **Avoid unused `with pkgs;`**: Prefix package names (`pkgs.git`) outside small package lists.
2. **Avoid unneeded `rec`**: Drop `rec` when attributes don't reference siblings in the same set.
3. **Remove dead bindings/args**: Remove unused `let` bindings and unused module arguments (`lib`, `config`, `values`).
4. **Module options**: Give options explicit `types.*`, `description`, `mkEnableOption` for booleans, and guard config with `lib.mkIf cfg.enable`.
