# ADR 005: Default Disabling of AGENTS.md and Repository Rules

- **Status:** Accepted
- **Evidence Level:** `documented` (`https://bob.ibm.com/docs/shell/configuration/bobshell-custom-rules`, `https://bob.ibm.com/docs/ide/configuration/rules`, Bob IDE 2.4.0, Bob Shell 2.2.0)

## Context
Bob IDE and Bob Shell automatically read `AGENTS.md` and `.bob/rules/` from the workspace root by default. Cloned open-source or third-party repositories may contain malicious prompt injections, instructions to disable safety checks, or requests to exfiltrate data when loaded into an agent session.

## Decision
1. Disable automatic loading of repository agent rules by default across the enterprise fleet via managed `settings.json`:
   ```json
   {
     "bob-code.useAgentRules": false,
     "bob-shell.useAgentRules": false
   }
   ```
2. Establish a clear, auditable, team-level exception procedure for trusted enterprise repositories:
   - Exception requests are submitted via Pull Request or ticket to the team's Ansible inventory or MDM group.
   - The Ansible variable `bob_hardening_enable_agent_rules: true` is enabled for the specific host/team group.
   - Standard turnaround SLA is 1 business day.
   - Local manual edits to `settings.json` are temporary and reverted by drift remediation.
3. Enforce Folder Trust (`security.folderTrust.enabled: true`) so that untrusted folders suppress rule loading unconditionally even if the setting is toggled.

## Consequences
- Protects developers from passive prompt injection attacks when opening unfamiliar repositories.
- Teams that rely on standard project guidance have a documented, managed path to enable rule loading.
