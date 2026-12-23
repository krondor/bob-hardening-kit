# Bob Control-Surface Inventory, Truth Table & Residual Risk Register

This document provides a comprehensive, audited control truth table and risk register for all IBM Bob configuration and content control surfaces across Bob IDE and Bob Shell.

---

## 1. What This Kit Cannot Do (Architectural Limits of IBM Bob)

To prevent security overclaims, the following structural limitations of IBM Bob are explicitly documented:
1. **Hooks Run with Full User Permissions**: Hooks are guardrails, not an operating system sandbox. A local user or local process running as the user can terminate, edit, or remove hook scripts in their own user space unless scripts are owned by root/admin with read-only permissions. Furthermore, Bob file tools can read hook files if located in readable paths.
2. **Fail-Open by Design**: If a hook script times out (default timeout: 10s), crashes, is killed, or is deleted, Bob proceeds with the user prompt or tool call (**fail-open**). The kit mitigates missing files via fail-closed policy launchers (`if [ -x script ]; then script; else exit 2; fi`), but cannot alter Bob's internal binary fail-open behavior on timeout or runtime process termination.
3. **No Prompt Rewriting**: `UserPromptSubmit` can only inspect/block (exit code `2`) or append additional context. It cannot redact or rewrite the prompt text.
4. **Arbitrary Shell Execution Escape**: `.bobignore` and workspace file sandbox settings filter Bob's built-in file tools (`read_file`, `write_file`, `grep`, `glob`), but do NOT filter arbitrary shell commands executed via `execute_command`. Arbitrary command execution is constrained only by the command sandbox or OS-level containment.
5. **Post-Execution Output Reaches the Model**: Outputs from `execute_command` and MCP servers reach model context directly and cannot be intercepted by `PreToolUse`.
6. **Command Prefix Matching Limitations**: `allowedExecutors` prefix matching does not parse command flags or parameters (e.g. `git diff --output=<path>`); `deniedCommands` can be bypassed via absolute paths, wrappers, or subshells.

---

## 2. Comprehensive Control Truth Table

| Control Surface | Target Path(s) | Writer | Control Class | User Bypass Vector | Local Admin Bypass | Root Bypass | Failure Mode | Evidence Level & Version | Residual Risk | Owner Decision Status |
|---|---|---|---|---|---|---|---|---|---|---|
| **Enterprise Policy File (Linux)** | `/etc/bob/policy.json` | Root / CM | `Prevented` | None if owned by root:root 0644. | Modify policy file. | Modify policy file. | Malformed or absent file silently disables all policies. | `documented` (IDE 2.4.0) / `unverified` (Shell) | Absent file disables policies until next CM run. | Approved by CSO & Platform Lead: Enforced via Ansible / MDM with atomic writes. |
| **Enterprise Policy Registry (Windows)** | `HKLM\Software\Policies\IBM\Bob` | SYSTEM / Admin | `Prevented` | None if HKLM set. (If omitted from HKLM, user can set in HKCU). | Modify registry. | Modify registry. | Missing HKLM key falls back to HKCU. | `documented` (IDE 2.4.0) / `unverified` (Shell) | User HKCU overrides if HKLM missing. | Approved by CSO: Enforce all policy keys explicitly in HKLM. |
| **Enterprise Managed Prefs (macOS)** | `com.ibm.bob` / MDM Profile | MDM / Admin | `Prevented` | None (MDM locked). | Remove profile. | Remove profile. | Absent profile leaves settings unmanaged. | `documented` (IDE 2.4.0) / `unverified` (Shell) | Unmanaged node lacks policy lock. | Approved by CSO: Profile enforced via Jamf / MDM payload. |
| **Global `.bobignore`** | `~/.bob/.bobignore` | User / CM | `Detected` | Edit local file; execute arbitrary shell commands. | Full overwrite. | Full overwrite. | File tool ignore bypassed via `execute_command`. | `documented` (IDE 2.4.0, Shell 2.2.0) | User edits file between CM runs. | Approved by Platform Engineering: Managed baseline drift-reverted; PreToolUse secondary containment. |
| **Project `.bobignore`** | `<project>/.bobignore` | Repo author | `Advisory` | Omit sensitive internal files in repo definition. | Full edit. | Full edit. | Sensitive repo files not filtered. | `documented` (IDE 2.4.0, Shell 2.2.0) | Repo ignores lack enterprise rules. | Approved by DevSecOps: Global `.bobignore` sets mandatory floor. |
| **Workspace `AGENTS.md`** | `<project>/AGENTS.md` | Repo author | `Detected` | Edit `settings.json` to toggle `useAgentRules: true`. | Full edit. | Full edit. | Malicious prompt injection in cloned repo. | `documented` (IDE 2.4.0, Shell 2.2.0) | User enables rules on rogue repo. | Approved by CSO: Disabled by default; opt-in per trusted repo via ticket. |
| **Global Rules** | `~/.bob/rules/*` | User / CM | `Detected` | Add rogue prompt rules in home directory. | Full edit. | Full edit. | Injected prompt alters model persona. | `documented` (IDE 2.4.0, Shell 2.2.0) | User rule tampering. | Approved by Security Team: Managed global rules drift-reverted via CM. |
| **Custom Modes** | `~/.bob/settings/custom_modes.yaml` | User / CM | `Detected` | Add custom mode requesting tool groups. | Full edit. | Full edit. | Mode includes dangerous groups. | `documented` (Conflict: IDE Project>Global, Shell Built-in>Global) | Mode requests execute/mcp. | Approved by CSO: DisabledAutoApprovalGroups locks UI approval toggles in IDE. |
| **Skills** | `~/.bob/skills/*`, `.bob/skills/*` | User / Repo | `Detected` | Create malicious multi-step skill script. | Full edit. | Full edit. | Skill executes unwanted workflow. | `documented` (IDE 2.4.0, Shell 2.2.0) | Rogue project skill. | Approved by CSO: DisabledAutoApprovalGroups: skill forces confirmation. |
| **Agent Personas** | `~/.bob/agents/*`, `.bob/agents/*` | User / Repo | `Detected` | Create persona widening subagent instructions. | Full edit. | Full edit. | Subagent spawned with expanded instructions. | `documented` (IDE 2.4.0, Shell 2.2.0) | Persona escalates subagent scope. | Approved by CSO: DisabledAutoApprovalGroups: subagent forces approval. |
| **Slash Commands** | `~/.bob/commands/*`, `.bob/commands/*` | User / Repo | `Detected` | Add markdown command embedding prompt injection. | Full edit. | Full edit. | User invokes compromised slash command. | `documented` (IDE 2.4.0, Shell 2.2.0) | Rogue custom command. | Approved by DevEx Lead: Managed global commands; Folder Trust blocks untrusted project commands. |
| **MCP Configuration** | `~/.bob/settings/mcp.json`, `.bob/mcp.json` | User / Repo | `Detected` | Configure rogue Stdio server; set `alwaysAllow`. | Full edit. | Full edit. | Local binary runs without approval. | `documented` (IDE 2.4.0, Shell 2.2.0) | `alwaysAllow` attempts auto-approval. | Approved by CSO: DisabledAutoApprovalGroups: mcp locks approval toggles. |
| **Folder Trust Store** | `~/.bob/trustedFolders.json` | User | `Detected` | Developer marks untrusted folder as trusted. | Full edit. | Full edit. | Untrusted folder gains full capabilities. | `documented` (Shell 2.2.0) | User trust misclassification. | Approved by SecOps: Pre-seed trusted parent roots; safe mode default. |
| **User & Project Hooks** | `settings.json` `hooks` key | User / Repo | `Detected` | Add user-level hook script injecting context. | Full edit. | Full edit. | User hook runs alongside policy hook. | `documented` (IDE 2.4.0, Shell 2.2.0) | User hook injects malicious context. | Approved by Security Platform Lead: EnforcedHooks runs first; drift remediation on settings. |
| **Plugins & Extensions** | IDE Extensions / Marketplace | User | `Prevented` (with policy) / `Detected` | Install unvetted marketplace extension bundling MCP/skills. | Full install. | Full install. | Rogue extension runs child processes. | `documented` (IDE 2.2.0 `AllowedExtensions`) | Unvetted extension installed. | Approved by CSO: `AllowedExtensions` policy restricts extension IDs. |
| **IDE Workspace Trust** | VS Code / Bob IDE Trust Store | User | `Detected` | Developer clicks 'Trust' on unvetted workspace. | Full edit. | Full edit. | Untrusted workspace gains full tool permissions. | `documented` (IDE 2.0.2) | User grants trust accidentally. | Approved by Security Team: Pre-seed trusted parent roots via managed config. |
| **Hook Scripts & Patterns** | `/etc/bob/hooks/*`, `patterns.json` | Root / Admin | `Prevented` | None if owned by root/admin with 0755/0644. | Modify scripts. | Modify scripts. | Script deletion causes fail-open unless launcher exits 2. | `documented` (IDE 2.0.2, Shell 2.0.2) | Tampering with pattern definitions. | Approved by Security Platform Team: Fail-closed launcher exits 2 on missing file; root ownership. |
| **Audit Log Store** | `/var/log/bob/audit.log` | Root / System | `Architecture Limit (Local Append-Only)` | None if root owned with 0600 or append-only. | Modify log. | Modify log. | Missing log directory drops audit events. | `unverified` (Local OS mechanism) | Audit log tampering on endpoint. | Approved by SecOps: Requires endpoint SIEM forwarder for centralized offload. |
| **User `settings.json`** | `~/.bob/settings/settings.json` | User / CM | `Detected` | Edit approval permissions or disable folder trust. | Full edit. | Full edit. | Permissions widened until next CM run. | `documented` (IDE 2.0.2, Shell 2.0.1) | User relaxes permissions locally. | Approved by Platform Lead: Scheduled CM drift remediation reverts file to baseline. |
| **Gateway & API Key Env** | `BOB_GATEWAY_URL`, `BOB_API_KEY` | User / Env | `Prevented` (with policy) / `Detected` | Export environment variables redirecting traffic. | Full export. | Full export. | API key takes precedence over SSO session. | `documented` (IDE 2.0.2, Shell 2.1.0) | Traffic redirection or credential override. | Approved by CSO: `GatewayUrl` enterprise policy pins backend endpoint. |

---

## 3. Residual Risk Register

| Risk ID | Threat Scenario | Likelihood | Impact | Compensating Controls | Architectural Decision |
|---|---|---|---|---|---|
| **RR-01** | User modifies `~/.bob/settings/settings.json` to widen permissions between scheduled Ansible runs. | Medium | Medium | Enterprise Group Policies lock core auto-approval toggles in IDE; Ansible detects and reverts drift on scheduled runs. | Documented design decision; optional OS file lock available. |
| **RR-02** | User executes out-of-workspace file reads via arbitrary shell commands in `execute_command` (e.g. `cat ~/.ssh/id_rsa`). | Medium | High | `DisabledAutoApprovalGroups: execute` requires interactive human approval for every command; command sandbox (`EnableSandbox` / `--sandbox`) restricts filesystem writes and network egress. Note: command text must be inspected by the human. | Documented boundary; developers required to review shell command text. |
| **RR-03** | Lifecycle hook times out (10s) or process crashes internally, allowing prompt or tool action to proceed (fail-open). | Low | High | Fail-closed launcher scripts exit 2 on missing/non-executable files; lightweight POSIX sh/PS1 scripts avoid external runtime dependencies; internal error trapping (`trap 'exit 2' ERR INT TERM`) exits 2 on unexpected script crashes. | Inherent Bob fail-open binary design documented; drift remediation restores files. |
| **RR-04** | Developer clones repo containing prompt injection in `AGENTS.md`. | High | High | `bob-code.useAgentRules: false` and `bob-shell.useAgentRules: false` deployed by default; Folder Trust blocks rule loading in untrusted repositories. | Default disabled; team opt-in exceptions require formal ticket review. |
| **RR-05** | Model tool output from `execute_command` or MCP servers containing sensitive data reaches context unscanned. | Low | Medium | Prompt DLP scanner blocks initial ingestion; `PreToolUse` scanner blocks reading sensitive workspace files. | Documented inherent architectural limitation of post-tool output streams. |

---

## 4. Hardened Isolation Tier (Containers, Dedicated Accounts, VMs)

For engineering teams working with highly restricted, regulated, or high-consequence data where process-level guardrails are insufficient:
1. **Containerized Execution**: Run Bob Shell inside a non-root Docker or Podman container with bind mounts strictly restricted to the project repository.
2. **Dedicated Low-Privilege Service Account**: Run Bob under a dedicated OS user account with no read access to developer home directories (`~/.ssh`, `~/.aws`, `~/.gnupg`).
3. **Dedicated Ephemeral VMs / VDI**: Provide isolated cloud workstations with network egress filtering restricted to corporate registries and the enterprise Bob Gateway.
