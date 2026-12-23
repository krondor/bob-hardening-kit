# ADR 004: Layered Workspace Containment Strategy

- **Status:** Accepted
- **Evidence Level:** `documented` (`https://bob.ibm.com/docs/shell/security/trusted-folders`, `https://bob.ibm.com/docs/ide/security/group-policies`, `https://bob.ibm.com/docs/ide/configuration/bobignore`, Bob IDE 2.4.0, Bob Shell 2.2.0)

## Context
Enterprise security requires containing Bob to the current project workspace to prevent unauthorized reading of sensitive files across the endpoint (e.g. `~/.ssh/`, `~/.aws/credentials`, `/etc/passwd`, other repositories). In complex developer workflows, projects often involve multi-root workspaces, monorepos, `.git` worktrees, and shared package caches (e.g. `~/.npm`, `~/.m2`). No single Bob control provides an absolute containment sandbox on its own.

## Decision
Implement a multi-layered defense-in-depth boundary:
1. **Settings Layer**: Configure `approval.permissionOptions` with `{"groupId": "read", "enableOutsideWorkspace": false}` in managed `settings.json`.
2. **Hook Layer**: Deploy a deterministic `PreToolUse` boundary hook that resolves real paths (evaluating symlinks and `..` traversal) and rejects any file tool targeting paths outside the workspace root with exit code `2`.
3. **Execution Sandbox**: Enable the command sandbox (`EnableSandbox` policy on IDE, `--sandbox` CLI flag on Shell) restricting command writes and network egress. (Note: `EnableSandbox` key schema on IDE is currently `unverified`).
4. **Folder Trust**: Enforce folder trust (`security.folderTrust.enabled: true`) so untrusted folders operate in safe mode.
5. **Multi-Root and Dependency Layouts**: Support multi-root workspaces and worktrees by resolving allowed roots from workspace settings or environment variables, prompting for explicit approval for hoisted parent package caches.
6. **OS Isolation Tier**: Document container, VM, or dedicated low-privilege user account execution as an optional tier for maximum isolation.

## Consequences
- File read/write tools cannot escape the workspace root even if auto-approval is misconfigured.
- Bypasses via arbitrary shell execution are constrained by the command sandbox.
