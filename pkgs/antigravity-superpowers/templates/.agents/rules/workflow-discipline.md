# Workflow Discipline Rules for Antigravity

## Core Guidelines

1. **Verify Before Asserting**:
   - Never claim a task, build, or test is passing without executing the verification command and inspecting output.
   - Cite exact observed exit status, file paths, and command results.

2. **Structured Tracking & Plans**:
   - Use `update_steps` for multi-step work and create artifacts when extensive reports or design plans are needed.
   - Keep progress concise and outcome-focused.

3. **Surgical Tool Precision**:
   - Use `read_file` with targeted `StartLine`/`EndLine` ranges, `edit_file` for surgical edits, `write_file` for new files, and `run_command` for builds and tests.
   - Never invent unverified paths, symbols, or command results.
