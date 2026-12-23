# ADR 005: Default Disabling of AGENTS.md and Repository Rules

- **Status:** Accepted
- **Evidence Level:** `documented` (bobshell-custom-rules documentation)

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
2. Document an auditable, team-level procedure for explicitly enabling `AGENTS.md` on vetted, trusted enterprise repositories.
3. Enforce Folder Trust (`security.folderTrust.enabled: true`) so that untrusted folders suppress rule loading unconditionally.

## Consequences
- Protects developers from passive prompt injection attacks when opening unfamiliar repositories.
- Teams that rely on standard project guidance can enable the setting after reviewing the repository contents.
