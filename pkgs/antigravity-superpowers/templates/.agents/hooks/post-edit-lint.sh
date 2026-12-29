#!/usr/bin/env bash
set -uo pipefail

# Read Antigravity PostToolUse JSON from stdin (falls back to $1 for manual runs).
FILE="${1:-}"
if [ -z "$FILE" ] && [ ! -t 0 ]; then
  if command -v python3 >/dev/null 2>&1; then
    FILE="$(python3 -c 'import json,sys; d=json.load(sys.stdin); print((d.get("toolCall") or {}).get("args",{}).get("Path",""))' 2>/dev/null || true)"
  elif command -v jq >/dev/null 2>&1; then
    FILE="$(jq -r '.toolCall.args.Path // ""' 2>/dev/null || true)"
  fi
fi

if [ -n "$FILE" ] && [ -f "$FILE" ]; then
  case "$FILE" in
    *.nix)
      command -v alejandra >/dev/null 2>&1 && alejandra -q "$FILE" >/dev/null 2>&1 || true
      ;;
    *.sh)
      command -v shfmt >/dev/null 2>&1 && shfmt -w "$FILE" >/dev/null 2>&1 || true
      ;;
    *.json|*.js|*.mjs|*.md)
      command -v prettier >/dev/null 2>&1 && prettier --write "$FILE" >/dev/null 2>&1 || true
      ;;
  esac
fi

printf '{}'
exit 0
