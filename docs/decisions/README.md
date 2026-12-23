# Architectural Decision Records (ADRs)

This directory contains records of architectural and security decisions made for the Bob Hardening Kit.

## Index

- [`001-hook-runtime-selection.md`](001-hook-runtime-selection.md): Dependency-free POSIX `sh` on macOS/Linux and PowerShell on Windows reading a shared pattern file.
- [`002-layered-enforcement-and-locking.md`](002-layered-enforcement-and-locking.md): Layered policy enforcement via OS policy sources and configuration management drift remediation.
- [`003-disabled-auto-approval-defaults.md`](003-disabled-auto-approval-defaults.md): Default `DisabledAutoApprovalGroups` locking all groups except `read` and `todo`.
- [`004-workspace-containment-strategy.md`](004-workspace-containment-strategy.md): Layered workspace containment combining `permissionOptions`, `PreToolUse` hooks, sandbox, and folder trust.
- [`005-agents-md-default-disabled.md`](005-agents-md-default-disabled.md): `AGENTS.md` and custom rules disabled by default with documented team-level opt-in procedures.
- [`006-platform-portability-and-golden-sync.md`](006-platform-portability-and-golden-sync.md): Platform portability across Ansible, Intune, Jamf, GPO, Puppet, Chef, Salt, golden-file synchronization, and operational invariants.
