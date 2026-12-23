# Bob Control Surfaces Overview

This document provides a top-level guide to the configuration and content surfaces governed by the Bob Hardening Kit.

For the exhaustive control-surface inventory, classification truth table, paths, and bypass analysis, see:
[`docs/reference/control-surfaces.md`](docs/reference/control-surfaces.md)

---

## Governed Control Surfaces

1. **Enterprise Policies (`/etc/bob/policy.json`, Registry, MDM Profile)**: Hard root-enforced constraints on auto-approval, hooks, telemetry, and gateway endpoints.
2. **Managed User Settings (`~/.bob/settings/settings.json`)**: Default permissions, workspace scoping (`approval.permissionOptions: [{"groupId": "read", "enableOutsideWorkspace": false}]`), and rule loading toggles (`bob-code.useAgentRules: false`, `bob-shell.useAgentRules: false`).
3. **Workspace & Folder Trust (`~/.bob/trustedFolders.json`)**: Safe mode execution boundary for unfamiliar repositories.
4. **Lifecycle Hooks (`EnforcedHooks`)**: Pre-tool and prompt-time DLP and workspace containment guardrails.
5. **Content Surfaces (`.bobignore`, `AGENTS.md`, Rules, Modes, Skills, Personas, Slash Commands, MCP Configuration)**: Managed configuration deployed by configuration management and drift-reverted.

---

## Enabling `AGENTS.md` and Project Rules (Auditable Exception Procedure)

By default, the Bob Hardening Kit disables automated loading of repository-level `AGENTS.md` and custom rules files to protect developers from indirect prompt injection in cloned repositories (`bob-code.useAgentRules: false`, `bob-shell.useAgentRules: false`).

To enable `AGENTS.md` loading for a vetted, trusted team project:
1. Ensure the workspace folder has been verified and marked as **Trusted** in Bob Shell / Bob IDE.
2. Submit an exception request (via PR or Jira ticket) to the team's endpoint inventory managing the endpoint:
   ```yaml
   # Host or group variable in Ansible inventory:
   bob_hardening_enable_agent_rules: true
   ```
3. Once approved and merged (standard SLA: 1 business day), the configuration management run will deploy `bob-code.useAgentRules: true` and `bob-shell.useAgentRules: true` in `~/.bob/settings/settings.json`.
4. *Important Note:* Manual edits made directly to local `settings.json` are temporary and will be reverted on the next scheduled Ansible drift-remediation pass.
