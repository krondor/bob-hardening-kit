# Developer Guide: Working with Hardened IBM Bob

This guide explains what changes when your workstation is hardened with the IBM Bob Enterprise Hardening Kit, why each control is in place, and how to maintain high development velocity.

---

## 1. Summary: What Changes for You

| Capability | Unhardened Default | Hardened Enterprise Baseline | Why This Exists |
|---|---|---|---|
| **In-Workspace File Reading** | Interactive or auto-approved | **Auto-approved inside project workspace** | You can search, grep, read, and index files with zero friction inside your project root. |
| **Out-of-Workspace File Reading** | Prompts or reads silently | **Prompts for confirmation; out-of-bounds blocked** | Out-of-workspace file requests prompt you for approval; unauthorized escapes (e.g. `~/.ssh`) are blocked by the boundary hook. |
| **File Edits & Code Generation** | Toggleable auto-approval | **Requires explicit approval per change** | Prevents unintended file overwrites, deletions, or unreviewed AI-generated code edits. |
| **Command Execution** | Toggleable auto-approval | **Requires explicit approval** (except safe read-only git queries) | Protects your terminal, environment variables, credentials, and system binaries from unreviewed command execution. |
| **MCP Tools** | Connects to any local server | **Manual approval for tool invocations** | Prevents unvetted third-party Stdio processes from executing unchecked. |
| **DLP Guardrails** | No prompt scanning | **Active prompt & tool content scanning** | Blocks accidental paste or transmission of private keys, payment card numbers, or sensitive credentials. |
| **Repository Rules (`AGENTS.md`)** | Auto-loaded from all repos | **Disabled by default; opt-in per trusted repo** | Protects you from indirect prompt injection when cloning unfamiliar or open-source repositories. |

---

## 2. In-Workspace Read Ergonomics (Zero Friction)

- **Reading files, symbols, and searching code (`read_file`, `grep`, `glob`, `list_files`)**: Automatically approved within your workspace root.
- **Multi-Root Workspaces, Monorepos & Worktrees**: Additional repository roots and worktrees can be added to your approved workspace list via workspace configuration or the `BOB_WORKSPACE_ROOTS` environment variable (see [Exceptions](#exceptions)).
- **Read-Only Git Commands**: Standard status queries (`git status`, `git diff`, `git log`) are auto-approved via `allowedExecutors` so Bob explains your branch state without constant confirmation dialogs. Note that commands with output flags (e.g. `git diff --output=...`) will prompt for approval.

---

## 3. What to Do When a Request is Blocked

When a lifecycle hook blocks an action (exit code `2`), it prints a structured, actionable block message to the terminal/chat window.

### Example Block Messages & Actions

1. **Prompt DLP Block**:
   ```
   [DLP-PROMPT-BLOCK] Potential Cloud API Token Detected.
   Reason: Your prompt contains a token matching a cloud provider credential pattern.
   Next Step: Remove the credential from your prompt. Use environment variables or mock secrets.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Remove the secret from your prompt text. If this is a synthetic test token in a test suite, see [Resolving False Positives](#resolving-dlp-false-positives).

2. **Workspace Containment Block**:
   ```
   [CONTAINMENT-BLOCK] Path Traversal Outside Workspace Root.
   Reason: The tool requested access to /Users/example/.ssh/id_rsa, which is outside the active workspace.
   Next Step: If this path is part of a monorepo or multi-root workspace, register it in approved workspace roots.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Restrict tool scope to the current project or configure multi-root approved paths.

3. **Config Surface Write Block**:
   ```
   [CONFIG-SURFACE-BLOCK] Automated Modification of Agent Rules Blocked.
   Reason: AI agent attempted to edit .bob/rules or AGENTS.md.
   Next Step: Rule files must be edited directly by the human developer.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Make the rule modification manually in your editor.

---

## 4. Exceptions & Approval Procedures {#exceptions}

### Resolving DLP False Positives
If a legitimate variable, hash, or code identifier triggers a DLP block:
1. **Verification**: Confirm the string contains no real sensitive customer data or credentials.
2. **Exception Request**: Submit an issue or pull request to update `hooks/patterns.json` with a refined negative lookahead or exception regex.
3. **Turnaround SLA**: Security Platform Team reviews pattern tuning requests within **4 business hours**.

### Multi-Root Workspaces, Monorepos & Worktrees
To authorize Bob to access multiple project roots or shared dependency caches (e.g. `~/.m2`, `~/.npm`):
1. Add the additional root directories to your project's `.bob/settings.json` under `workspace.roots`:
   ```json
   {
     "workspace": {
       "roots": [
         "../shared-libraries",
         "../core-services"
       ]
     }
   }
   ```
2. The `PreToolUse` boundary hook validates paths against all registered workspace roots.

### Enabling `AGENTS.md` and Rules for a Trusted Team Repository
To enable `AGENTS.md` and custom rules for an approved enterprise project:
1. Ensure the repository folder is marked as **Trusted** in Bob.
2. Submit a request (PR to Ansible inventory or MDM group ticket) setting:
   ```yaml
   bob_hardening_enable_agent_rules: true
   ```
3. **Approval Owner**: Team Lead or Security Champion.
4. **SLA**: 1 business day.
5. *Note:* Local manual edits to `settings.json` will be reverted on the next scheduled Ansible drift-remediation pass.

### Vetting New MCP Servers or IDE Extensions
To request an enterprise-approved MCP server or IDE extension:
1. Submit an extension/MCP vetting request to the Security Architecture team.
2. Approved entries are added to the central `mcp.json` or `AllowedExtensions` Group Policy baseline.
3. **Turnaround SLA**: 2 business days for reviewed Stdio/HTTP servers.

---

## 5. Performance & Approval Expectations (Baseline vs Hardened)

| Metric | Unhardened Baseline | Hardened Kit Target | Verified / Budget |
|---|---|---|---|
| **In-Workspace Read Approvals** | 0 prompts (with auto-approve) | **0 prompts** | Budget: 0 additional prompts |
| **File Edit Approvals** | 0 prompts (if auto-approved) | **1 prompt per edit set** | Security boundary |
| **Command Execution Approvals** | 0 prompts (if auto-approved) | **1 prompt per command** (0 for read-only git) | Security boundary |
| **Prompt Hook Latency (p95)** | N/A | **< 250 ms** (POSIX) / **< 500 ms** (Windows) | Well below 10s timeout |
| **Tool Hook Latency (p95)** | N/A | **< 500 ms** | Well below 10s timeout |
| **DLP False-Positive Rate** | N/A | **<= 1.0%** on benign developer code | Tested against corpus |
