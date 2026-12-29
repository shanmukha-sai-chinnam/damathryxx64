#!/usr/bin/env bash
set -uo pipefail

# Read Antigravity Stop hook JSON from stdin and fail open cleanly on manual runs.
ROOT="${PWD}"
if [ ! -t 0 ] && command -v python3 >/dev/null 2>&1; then
  PARSED="$(python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    print("SKIP")
    raise SystemExit(0)
if d.get("continuationActive") or d.get("fullyIdle") is False or d.get("terminationReason") != "NO_TOOL_CALL":
    print("SKIP")
    raise SystemExit(0)
paths = d.get("workspacePaths") or []
print("RUN:" + (paths[0] if paths else ""))
' 2>/dev/null || echo "SKIP")"

  case "$PARSED" in
    SKIP)
      printf '{}'
      exit 0
      ;;
    RUN:*)
      CANDIDATE="${PARSED#RUN:}"
      [ -n "$CANDIDATE" ] && ROOT="$CANDIDATE"
      ;;
  esac
fi

cd "$ROOT" 2>/dev/null || { printf '{}'; exit 0; }

if [ -f "package.json" ] && command -v npm >/dev/null 2>&1; then
  if ! npm test >/dev/null 2>&1; then
    printf '{"decision":"continue","reason":"npm test failed before stop; inspect test output and fix failures."}'
    exit 0
  fi
fi

if [ -f ".agents/tests/run-tests.sh" ]; then
  if ! bash .agents/tests/run-tests.sh >/dev/null 2>&1; then
    printf '{"decision":"continue","reason":".agents/tests/run-tests.sh failed before stop."}'
    exit 0
  fi
fi

printf '{}'
exit 0
