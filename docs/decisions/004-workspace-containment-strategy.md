# ADR 004: Layered Workspace Containment Strategy

- **Status:** Accepted
- **Evidence Level:** `documented` (tools and sandbox documentation)

## Context
Enterprise security requires containing Bob to the current project workspace to prevent unauthorized reading of sensitive files across the endpoint (e.g. `~/.ssh/`, `~/.aws/credentials`, `/etc/passwd`, other repositories). No single Bob control provides an absolute containment sandbox on its own.

## Decision
Implement a multi-layered defense-in-depth boundary:
1. **Settings Layer**: Configure `approval.permissionOptions` with `{"groupId": "read", "enableOutsideWorkspace": false}` in managed `settings.json`.
2. **Hook Layer**: Deploy a deterministic `PreToolUse` boundary hook that resolves real paths (evaluating symlinks and `..` traversal) and rejects any file tool targeting paths outside the workspace root with exit code `2`.
3. **Execution Sandbox**: Enable the command sandbox (`EnableSandbox` policy, `--sandbox` CLI flag) restricting command writes and network egress.
4. **Folder Trust**: Enforce folder trust (`security.folderTrust.enabled: true`) so untrusted folders operate in safe mode.
5. **OS Isolation Tier**: Document container, VM, or dedicated low-privilege user account execution as an optional tier for maximum isolation.

## Consequences
- File read/write tools cannot escape the workspace root even if auto-approval is misconfigured.
- Bypasses via arbitrary shell execution are constrained by the command sandbox.
