# Bob Control Surfaces Overview

This document provides a top-level guide to the configuration and content surfaces governed by the Bob Hardening Kit.

For the exhaustive control-surface inventory, classification truth table, paths, and bypass analysis, see:
[`docs/reference/control-surfaces.md`](docs/reference/control-surfaces.md)

---

## Governed Control Surfaces

1. **Enterprise Policies (`/etc/bob/policy.json`, Registry, MDM Profile)**: Hard root-enforced constraints on auto-approval, hooks, telemetry, and gateway endpoints.
2. **Managed User Settings (`~/.bob/settings/settings.json`)**: Default permissions, workspace scoping (`enableOutsideWorkspace: false`), and rule loading toggles (`bob-code.useAgentRules: false`, `bob-shell.useAgentRules: false`).
3. **Workspace & Folder Trust (`~/.bob/trustedFolders.json`)**: Safe mode execution boundary for unfamiliar repositories.
4. **Lifecycle Hooks (`EnforcedHooks`)**: Pre-tool and prompt-time DLP and workspace containment guardrails.
5. **Content Surfaces (`.bobignore`, `AGENTS.md`, Rules, Modes, Skills, Personas, Slash Commands, MCP Configuration)**: Managed configuration deployed by configuration management and drift-reverted.

---

## Enabling `AGENTS.md` and Project Rules (User-Toggleable Procedure)

By default, the Bob Hardening Kit disables automated loading of repository-level `AGENTS.md` and custom rules files to protect developers from indirect prompt injection in cloned repositories (`bob-code.useAgentRules: false`, `bob-shell.useAgentRules: false`).

To enable `AGENTS.md` loading for a specific trusted project:
1. Ensure the workspace folder has been verified and marked as **Trusted** in Bob Shell / Bob IDE.
2. Update the team-specific Ansible variable or user setting:
   ```json
   {
     "bob-code.useAgentRules": true,
     "bob-shell.useAgentRules": true
   }
   ```
3. Verify that the project's `AGENTS.md` does not contain untrusted external instructions or attempts to widen tool permissions.
