# ADR 003: Default Disabled Auto-Approval Groups

- **Status:** Accepted
- **Evidence Level:** `documented` (DisabledAutoApprovalGroups policy documentation)

## Context
Bob allows users to toggle auto-approval across nine tool permission groups: `read`, `edit`, `execute`, `mcp`, `skill`, `todo`, `subtask`, `subagent`, and `mode`. Auto-approving dangerous actions like arbitrary shell commands (`execute`), file modifications (`edit`), or unvetted external tool calls (`mcp`) creates severe risks of data destruction or exfiltration.

## Decision
1. Set the enterprise policy `DisabledAutoApprovalGroups` to:
   ```
   edit,execute,mcp,skill,subtask,subagent,mode
   ```
2. Leave `read` and `todo` excluded from `DisabledAutoApprovalGroups`.
3. Constrain `read` auto-approval strictly to within the active workspace using `approval.permissionOptions` (`enableOutsideWorkspace: false`) and a `PreToolUse` boundary hook.

## Consequences
- File edits, command execution, MCP calls, and agent spawning permanently require explicit interactive human approval.
- Code search and file reading remain low-friction within the workspace root, preserving developer productivity.
