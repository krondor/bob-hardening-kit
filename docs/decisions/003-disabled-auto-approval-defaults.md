# ADR 003: Default Disabled Auto-Approval Groups

- **Status:** Accepted
- **Evidence Level:** `documented` (`https://bob.ibm.com/docs/ide/security/group-policies`, `https://bob.ibm.com/docs/shell/configuration/approval-settings`, Bob IDE 2.4.0, Bob Shell 2.2.0)

## Context
Bob allows users to toggle auto-approval across nine tool permission groups: `read`, `edit`, `execute`, `mcp`, `skill`, `todo`, `subtask`, `subagent`, and `mode`. Auto-approving dangerous actions like arbitrary shell commands (`execute`), file modifications (`edit`), or unvetted external tool calls (`mcp`) creates severe risks of data destruction or exfiltration.

## Decision
1. Set the enterprise policy `DisabledAutoApprovalGroups` to:
   ```
   edit,execute,mcp,skill,subtask,subagent,mode
   ```
2. Leave `read` and `todo` excluded from `DisabledAutoApprovalGroups`.
3. Constrain `read` auto-approval strictly to within the active workspace using `approval.permissionOptions` (`enableOutsideWorkspace: false`) and a `PreToolUse` boundary hook. Note that while `permissionOptions` is formally documented for Bob Shell, its support in Bob IDE is currently `unverified` and thus backstopped by the `PreToolUse` boundary hook.
4. Locking `skill` and `mode` ensures developers must explicitly approve mode switches and skill invocations, preventing automated privilege escalation through untrusted project skills.

## Consequences
- File edits, command execution, MCP calls, and agent spawning permanently require explicit interactive human approval.
- Code search and file reading remain low-friction within the workspace root, preserving developer productivity.
