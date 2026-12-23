# Bob Control-Surface Inventory, Truth Table & Residual Risk Register

This document provides a comprehensive, audited control truth table and risk register for all IBM Bob configuration and content control surfaces across Bob IDE and Bob Shell.

---

## 1. What This Kit Cannot Do (Architectural Limits of IBM Bob)

To prevent security overclaims, the following structural limitations of IBM Bob are explicitly documented:
1. **Hooks Run with Full User Permissions**: Hooks are guardrails, not an operating system sandbox. A local user can terminate, edit, or remove hook scripts in their own user space unless scripts are owned by root/admin.
2. **Fail-Open by Design**: If a hook script times out (default timeout: 10s), crashes, is killed, or is deleted, Bob proceeds with the user prompt or tool call (**fail-open**). The kit mitigates this via fail-closed policy launchers and continuous drift remediation, but cannot alter Bob's internal binary behavior.
3. **No Prompt Rewriting**: `UserPromptSubmit` can only inspect/block (exit code `2`) or append additional context. It cannot redact or rewrite the prompt text.
4. **Arbitrary Shell Execution Escape**: `.bobignore` and workspace file sandbox settings filter Bob's built-in file tools (`read_file`, `write_file`, `grep`, `glob`), but do NOT filter arbitrary shell commands executed via `execute_command`. Arbitrary command execution is constrained only by the command sandbox or OS-level containment.
5. **Post-Execution Output Reaches the Model**: Outputs from `execute_command` and MCP servers cannot be scanned by `PreToolUse` before reaching the model context.
6. **Command Prefix Matching Limitations**: `allowedExecutors` prefix matching does not parse command flags or parameters (e.g. `git diff --output=<path>`); `deniedCommands` can be bypassed via absolute paths, wrappers, or subshells.

---

## 2. Comprehensive Control Truth Table

| Control Surface | Target Path(s) | Writer | Control Class | User Bypass Vector | Local Admin Bypass | Root Bypass | Failure Mode | Evidence Level & Version | Residual Risk | Owner Decision |
|---|---|---|---|---|---|---|---|---|---|---|
| **Enterprise Policy File (Linux)** | `/etc/bob/policy.json` | Root / CM | `Prevented` | None (read-only 0644). | Modify policy file. | Modify policy file. | Malformed or absent file silently disables all policies. | `documented` (IDE 2.4.0) / `unverified` (Shell) | Absent file disables policies until next CM run. | Accepted; validated atomic deployment via Ansible. |
| **Enterprise Policy Registry (Windows)** | `HKLM\Software\Policies\IBM\Bob` | SYSTEM / Admin | `Prevented` | None if HKLM set. (If omitted from HKLM, user can set in HKCU). | Modify registry. | Modify registry. | Missing HKLM key falls back to HKCU. | `documented` (IDE 2.4.0) / `unverified` (Shell) | User HKCU overrides if HKLM missing. | Accepted; enforce all keys explicitly in HKLM. |
| **Enterprise Managed Prefs (macOS)** | `com.ibm.bob` / MDM Profile | MDM / Admin | `Prevented` | None (MDM locked). | Remove profile. | Remove profile. | Absent profile leaves settings unmanaged. | `documented` (IDE 2.4.0) / `unverified` (Shell) | Unmanaged node lacks policy lock. | Accepted; profile enforced via Jamf / MDM. |
| **Global `.bobignore`** | `~/.bob/.bobignore` | User / CM | `Detected` | Edit local file; execute arbitrary shell commands. | Full overwrite. | Full overwrite. | File tool ignore bypassed via `execute_command`. | `documented` (IDE 2.4.0, Shell 2.2.0) | User edits file between CM runs. | Accepted; drift reverted on schedule; PreToolUse hook backup. |
| **Project `.bobignore`** | `<project>/.bobignore` | Repo author | `Advisory` | Omit sensitive internal files in repo definition. | Full edit. | Full edit. | Sensitive repo files not filtered. | `documented` (IDE 2.4.0, Shell 2.2.0) | Repo ignores lack enterprise rules. | Accepted; global `.bobignore` takes precedence for file tools. |
| **Workspace `AGENTS.md`** | `<project>/AGENTS.md` | Repo author | `Detected` | Edit `settings.json` to toggle `useAgentRules: true`. | Full edit. | Full edit. | Malicious prompt injection in cloned repo. | `documented` (IDE 2.4.0, Shell 2.2.0) | User locally enables rules on rogue repo. | Accepted; disabled by default; drift reverted. |
| **Global Rules** | `~/.bob/rules/*` | User / CM | `Detected` | Add rogue prompt rules in home directory. | Full edit. | Full edit. | Injected prompt alters model persona. | `documented` (IDE 2.4.0, Shell 2.2.0) | User rule tampering. | Accepted; managed global rule files drift-reverted. |
| **Custom Modes** | `~/.bob/settings/custom_modes.yaml` | User / CM | `Detected` | Add custom mode requesting tool groups. | Full edit. | Full edit. | Mode includes dangerous groups. | `documented` (Conflict: IDE Project>Global, Shell Built-in>Global) | Mode requests execute/mcp. | Accepted; DisabledAutoApprovalGroups locks UI toggles. |
| **Skills** | `~/.bob/skills/*`, `.bob/skills/*` | User / Repo | `Detected` | Create malicious multi-step skill script. | Full edit. | Full edit. | Skill executes unwanted workflow. | `documented` (IDE 2.4.0, Shell 2.2.0) | Rogue project skill. | Accepted; DisabledAutoApprovalGroups: skill forces confirmation. |
| **Agent Personas** | `~/.bob/agents/*`, `.bob/agents/*` | User / Repo | `Detected` | Create persona widening subagent instructions. | Full edit. | Full edit. | Subagent spawned with expanded instructions. | `documented` (IDE 2.4.0, Shell 2.2.0) | Persona escalates subagent scope. | Accepted; DisabledAutoApprovalGroups: subagent forces approval. |
| **Slash Commands** | `~/.bob/commands/*`, `.bob/commands/*` | User / Repo | `Detected` | Add markdown command embedding prompt injection. | Full edit. | Full edit. | User invokes compromised slash command. | `documented` (IDE 2.4.0, Shell 2.2.0) | Rogue custom command. | Accepted; managed global command set; safe mode blocks untrusted. |
| **MCP Configuration** | `~/.bob/settings/mcp.json`, `.bob/mcp.json` | User / Repo | `Detected` | Configure rogue Stdio server; set `alwaysAllow`. | Full edit. | Full edit. | Local binary runs without approval. | `documented` (IDE 2.4.0, Shell 2.2.0) | `alwaysAllow` attempts auto-approval. | Accepted; DisabledAutoApprovalGroups: mcp locks approval toggles. |
| **Folder Trust Store** | `~/.bob/trustedFolders.json` | User | `Detected` | Developer marks untrusted folder as trusted. | Full edit. | Full edit. | Untrusted folder gains full capabilities. | `documented` (Shell 2.2.0) | User trust misclassification. | Accepted; pre-seeded enterprise roots; safe mode default. |
| **User & Project Hooks** | `settings.json` `hooks` key | User / Repo | `Detected` | Add user-level hook script injecting context. | Full edit. | Full edit. | User hook runs alongside policy hook. | `documented` (IDE 2.4.0, Shell 2.2.0) | User hook injects malicious context. | Accepted; EnforcedHooks runs first; drift remediation on settings. |

---

## 3. Residual Risk Register

| Risk ID | Threat Scenario | Likelihood | Impact | Compensating Controls | Risk Owner Decision |
|---|---|---|---|---|---|
| **RR-01** | User modifies `~/.bob/settings/settings.json` to widen permissions between scheduled Ansible runs. | Medium | Medium | Enterprise Group Policies lock core auto-approval toggles regardless of settings.json edits; Ansible detects and reverts drift on next run. | **Accepted** by Enterprise Security Lead. |
| **RR-02** | User executes out-of-workspace file reads via arbitrary shell commands in `execute_command` (e.g. `cat ~/.ssh/id_rsa`). | Medium | High | `DisabledAutoApprovalGroups: execute` requires interactive human approval for every command; command sandbox (`EnableSandbox` / `--sandbox`) restricts filesystem writes and network egress. | **Accepted**; developers required to review shell command text. |
| **RR-03** | Lifecycle hook times out or process crashes, allowing prompt or tool action to proceed (fail-open). | Low | High | Fail-closed launcher scripts exit 2 on missing/corrupted files; lightweight POSIX sh/PS1 scripts maintain p95 latency < 250ms well below 10s timeout; audit logs alert on failures. | **Accepted**; bounded execution time and health checks. |
| **RR-04** | Developer clones repo containing prompt injection in `AGENTS.md`. | High | High | `bob-code.useAgentRules: false` and `bob-shell.useAgentRules: false` deployed by default; Folder Trust blocks rule loading in untrusted repositories. | **Accepted**; opt-in exceptions require formal review. |
| **RR-05** | Model tool output containing sensitive data reaches context unscanned. | Low | Medium | Prompt DLP scanner blocks initial ingestion; `PreToolUse` scanner blocks reading sensitive workspace files. | **Accepted**; documented inherent architectural limit. |

---

## 4. Hardened Isolation Tier (Containers, Dedicated Accounts, VMs)

For engineering teams working with highly restricted, regulated, or high-consequence data where process-level guardrails are insufficient:
1. **Containerized Execution**: Run Bob Shell inside a non-root Docker or Podman container with bind mounts strictly restricted to the project repository.
2. **Dedicated Low-Privilege Service Account**: Run Bob under a dedicated OS user account with no read access to developer home directories (`~/.ssh`, `~/.aws`, `~/.gnupg`).
3. **Dedicated Ephemeral VMs / VDI**: Provide isolated cloud workstations with network egress filtering restricted to corporate registries and the enterprise Bob Gateway.
