#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
AGENT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$AGENT_DIR/.." && pwd)"

PASS_COUNT=0
FAIL_COUNT=0

pass() {
  echo "  [PASS] $1"
  PASS_COUNT=$((PASS_COUNT + 1))
}

fail() {
  echo "  [FAIL] $1"
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

require_file() {
  local path="$1"
  if [ -f "$path" ]; then
    pass "File exists: $path"
  else
    fail "Missing file: $path"
  fi
}

require_absent() {
  local path="$1"
  if [ ! -e "$path" ]; then
    pass "File absent (as expected): $path"
  else
    fail "File should be absent: $path"
  fi
}

echo "========================================"
echo " Antigravity Profile Checks"
echo "========================================"
echo ""

echo "Checking required files..."

required_files=(
  "$AGENT_DIR/AGENTS.md"
  "$AGENT_DIR/INSTALL.md"
  "$AGENT_DIR/hooks.json"
  "$AGENT_DIR/hooks/post-edit-lint.sh"
  "$AGENT_DIR/hooks/pre-complete-verify.sh"
  "$AGENT_DIR/rules/workflow-discipline.md"
  "$AGENT_DIR/agents/code-reviewer.md"
  "$AGENT_DIR/agents/wsl-systems-specialist.md"
  "$SCRIPT_DIR/check-antigravity-profile.sh"
  "$SCRIPT_DIR/run-tests.sh"
)

for file in "${required_files[@]}"; do
  require_file "$file"
done

require_absent "$ROOT_DIR/docs/plans/task.md"

required_skills=(
  "anti-slop-writing"
  "autonomous-execution"
  "nix-code-audit"
  "nix-flake-management"
  "nixos-system-rebuild"
  "nixos-wsl-interop"
  "outcome-driven-reporting"
  "persistent-memory-protocol"
  "systematic-debugging"
  "windows-wsl-host-bridge"
)

for skill in "${required_skills[@]}"; do
  require_file "$AGENT_DIR/skills/$skill/SKILL.md"
done

echo ""
echo "Checking skill and agent frontmatter..."

for skill in "${required_skills[@]}"; do
  file="$AGENT_DIR/skills/$skill/SKILL.md"

  if grep -Eq '^---$' "$file"; then
    pass "$skill has frontmatter delimiters"
  else
    fail "$skill missing frontmatter delimiters"
  fi

  if grep -Eq '^name:[[:space:]]*[^[:space:]].*$' "$file"; then
    pass "$skill has name field"
  else
    fail "$skill missing name field"
  fi

  if grep -Eq '^description:[[:space:]]*[^[:space:]].*$' "$file"; then
    pass "$skill has description field"
  else
    fail "$skill missing description field"
  fi
done

for agent in code-reviewer wsl-systems-specialist; do
  file="$AGENT_DIR/agents/$agent.md"
  if grep -Eq '^name:[[:space:]]*[^[:space:]].*$' "$file" && grep -Eq '^subagent:[[:space:]]*(true|false)' "$file"; then
    pass "Agent $agent has modern Antigravity frontmatter"
  else
    fail "Agent $agent missing required Antigravity frontmatter"
  fi
done

echo ""
echo "Checking for unsupported legacy instructions..."

legacy_patterns=(
  'Create TodoWrite'
  'Mark task complete in TodoWrite'
  'Use TodoWrite'
  'task_boundary'
  'find_by_name'
  'view_file_outline'
  'replace_file_content'
)

for pattern in "${legacy_patterns[@]}"; do
  if grep -RqsE "$pattern" "$AGENT_DIR/skills" "$AGENT_DIR/AGENTS.md"; then
    fail "Legacy pattern found: $pattern"
  else
    pass "Legacy pattern absent: $pattern"
  fi
done

echo ""
echo "Checking AGENTS tool surface contract..."

mapping_checks=(
  'read_file'
  'edit_file'
  'write_file'
  'run_command'
  'manage_task'
  'schedule'
  'invoke_subagent'
  'mcp_\*'
)

for pattern in "${mapping_checks[@]}"; do
  if grep -Eq "$pattern" "$AGENT_DIR/AGENTS.md"; then
    pass "AGENTS references tool: $pattern"
  else
    fail "AGENTS missing tool: $pattern"
  fi
done

echo ""
echo "========================================"
echo " Summary"
echo "========================================"
echo "  Passed: $PASS_COUNT"
echo "  Failed: $FAIL_COUNT"
echo ""

if [ "$FAIL_COUNT" -gt 0 ]; then
  echo "STATUS: FAILED"
  exit 1
fi

echo "STATUS: PASSED"
