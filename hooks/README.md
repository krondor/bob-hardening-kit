# Lifecycle Hooks (`hooks/`)

This directory contains DLP and boundary enforcement hook scripts configured via Bob's `EnforcedHooks` mechanism.

## Contents
- `prompt_scanner.sh` / `prompt_scanner.ps1`: `UserPromptSubmit` hooks scanning user input for sensitive identifiers.
- `tool_boundary.sh` / `tool_boundary.ps1`: `PreToolUse` hooks enforcing workspace boundary containment and read DLP.
- `patterns.json`: Shared regular expression pattern definitions.
