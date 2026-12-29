# Zero Drift & Single Source of Truth

1. Read paths and identities from `values.json` (`lib/values.nix` / `dots-val`) instead of hardcoding machine paths.
2. Run `dots-validate` before committing Nix changes; never bypass `.githooks/pre-commit` with `--no-verify`.
3. Never run `dots-switch` or `nixos-rebuild switch` unless explicitly requested by the user.
4. Keep Python/Node utilities out of long inline Nix strings (`pkgs/` modules with unit tests alongside).
