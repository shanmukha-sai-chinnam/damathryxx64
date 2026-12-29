# Install Antigravity Superpowers Profile

Standalone `.agents/` profile for Antigravity workspaces and `~/.gemini/config/` global setups.

## Prerequisites

- Antigravity App, Antigravity CLI (`agy`), or IDE extension installed
- Node.js 24+

## Install

From your project root:

```bash
antigravity-superpowers init
```

Or with Nix flake, MCP, and lifecycle hooks enabled:

```bash
antigravity-superpowers init --nix --mcp --hooks
```

To install skills, custom agents, MCP config, and hooks globally into `~/.gemini/config/`:

```bash
antigravity-superpowers init --global --mcp --hooks
```

## What Gets Installed

- `.agents/AGENTS.md` (with `.agent -> .agents` compatibility symlink)
- `.agents/agents/*` (`code-reviewer.md`, `wsl-systems-specialist.md`)
- `.agents/skills/*`
- `.agents/rules/*`
- `.agents/hooks.json` and `.agents/hooks/*`
- `.agents/tests/*`

## Verify Profile

From your target project root:

```bash
bash .agents/tests/run-tests.sh
```

## Usage Notes

- Uses `.agents/` discovery roots with progressive-disclosure skills and custom YAML-frontmatter subagents.
- Built-in Antigravity subagents (`research`, `browser`, `image-generator`, `self`) complement workspace agents.

## Update

Re-run with `--force` to refresh templates, then re-verify:

```bash
antigravity-superpowers init --force && bash .agents/tests/run-tests.sh
```
