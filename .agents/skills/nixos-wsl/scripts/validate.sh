#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel)"
cd "$REPO_DIR"

echo "==> Working directory: $REPO_DIR"

if command -v dots-validate >/dev/null 2>&1; then
  dots-validate
else
  nix fmt -- .
  statix check .
  deadnix .
  nix flake check --impure
fi

echo "==> Building NixOS system derivation..."
nixos-rebuild build --flake .#nixos --impure

echo "==> All end-to-end validations, lints, and builds passed successfully!"
