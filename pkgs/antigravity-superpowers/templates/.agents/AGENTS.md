# Superpowers for Antigravity

Disciplined workflow profile for Antigravity agent sessions across NixOS-WSL and developer workspaces.

## Core Rules

1. Load skills via `read_file` from `.agents/skills/<skill-name>/SKILL.md` or `~/.gemini/config/skills/<skill-name>/SKILL.md`.
2. Keep execution inside the active NixOS-WSL environment when targeting NixOS/Linux projects.
3. Use `update_steps` for multi-step work and artifacts when structured plans or reports are appropriate.
4. Provide observed command evidence before making completion assertions.

## Antigravity Tool Surface

- Skill loading & file inspection -> `read_file` (with `StartLine`/`EndLine` ranges)
- File editing & creation -> `edit_file`, `write_file`
- Shell execution & background jobs -> `run_command`, `manage_task`
- Multi-step checklists & schedules -> `update_steps`, `schedule`
- Subagent delegation -> `invoke_subagent`, `send_message`
- Web & user clarification -> `search_web`, `ask_question`
- MCP integrations -> `mcp_*` tools / `call_mcp_tool`

## Customization Discovery Roots

1. **Workspace Root**: `.agents/` (with `.agent/` backward-compatibility symlink)
   - `skills/<skill_name>/SKILL.md`
   - `rules/*.md`, `AGENTS.md`, `hooks.json`, `mcp_config.json`
2. **Global Root**: `~/.gemini/config/`
   - `skills/<skill_name>/SKILL.md`
   - `rules/*.md`, `AGENTS.md`, `hooks.json`, `mcp_config.json`

## Verification Discipline

Before claiming a task is done:
1. Run the project verification command(s) (tests, linters, builds).
2. Confirm exit status `0` and check actual output.
3. Report only verified results and file paths.
