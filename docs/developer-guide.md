# Developer Guide: Working with Hardened IBM Bob

This guide explains what changes when your workstation is hardened with the IBM Bob Enterprise Hardening Kit, why each control is in place, and how to maintain high development velocity across your projects.

---

## 1. Summary: What Changes for You

| Capability | Unhardened Default | Hardened Enterprise Baseline | Why This Exists |
|---|---|---|---|
| **In-Workspace File Reading** | Interactive or auto-approved | **Auto-approved inside project workspace** | You can search, grep, read, and index files with zero friction inside your project root. |
| **Out-of-Workspace File Reading** | Prompts or reads silently | **Prompts for confirmation; out-of-bounds blocked** | Out-of-workspace file requests prompt you for approval; unauthorized escapes (e.g. `~/.ssh`) are blocked by the boundary hook. |
| **File Edits & Code Generation** | Toggleable auto-approval | **Requires explicit approval per change** | Prevents unintended file overwrites, deletions, or unreviewed AI-generated code edits. |
| **Command Execution** | Toggleable auto-approval | **Requires explicit approval** (read-only git prefix allowed) | Protects your terminal, environment variables, credentials, and system binaries from unreviewed command execution. |
| **MCP Tools** | Connects to any local server | **Manual approval for tool invocations** | Prevents unvetted third-party Stdio processes from executing unchecked. |
| **DLP Guardrails** | No prompt scanning | **Active prompt & tool content scanning** | Blocks accidental paste or transmission of private keys, payment card numbers, or sensitive credentials. |
| **Repository Rules (`AGENTS.md`)** | Auto-loaded from all repos | **Disabled by default; opt-in per trusted host/group** | Protects you from indirect prompt injection when cloning unfamiliar or open-source repositories. |

---

## 2. In-Workspace Read Ergonomics (Zero Friction)

- **Reading files, symbols, and searching code (`read_file`, `grep`, `glob`, `list_files`)**: Automatically approved within your workspace root.
- **Office and PDF Reading (`office_read`)**: Reading in-workspace documentation (.docx, .xlsx, .pptx, and PDF) completes smoothly without additional confirmation.
- **Read-Only Git Commands**: Standard status queries (`git status`, `git diff`, `git log`, `git rev-parse`) are auto-approved via `allowedExecutors` so Bob explains your branch state without constant confirmation dialogs. Note that write operations, pushes (`git push`), or commands with output redirection flags (e.g. `git diff --output=...`) require explicit interactive approval.
- **Multi-Root Workspaces & Monorepos**: In Bob IDE, multi-root projects must be opened via an approved VS Code Multi-Root Workspace file (`.code-workspace`). In Bob Shell, register the common parent directory as a trusted parent using the `/permissions` dialog (`TRUST_PARENT` in `~/.bob/trustedFolders.json`).

---

## 3. What to Do When a Request is Blocked

When a lifecycle hook blocks an action (exit code `2`), it prints a structured, actionable block message to the terminal or chat window.

### Example Block Messages & Developer Actions

1. **Prompt DLP Block (API Key or Credential)**:
   ```
   [DLP-PROMPT-BLOCK] Potential Cloud API Token Detected.
   Reason: Your prompt contains a token matching a cloud provider credential pattern.
   Next Step: Remove the credential from your prompt. Use environment variables or mock secrets.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Remove the secret from your prompt text. If this is a synthetic test token in a test suite, see [Resolving False Positives](#resolving-dlp-false-positives).

2. **Prompt DLP Block (Payment Card / National ID)**:
   ```
   [DLP-PROMPT-BLOCK] Payment Card Number Detected.
   Reason: Your prompt contains a number matching a Luhn-valid payment card pattern.
   Next Step: Replace test card numbers with dummy placeholder strings (e.g., CARD_NUMBER_PLACEHOLDER).
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Replace the card number with non-Luhn synthetic placeholders.

3. **Workspace Containment Block (Path Escape / Symlink Traversal)**:
   ```
   [CONTAINMENT-BLOCK] Path Traversal Outside Workspace Root.
   Reason: The tool requested access to /Users/example/.ssh/id_rsa, which is outside the active workspace.
   Next Step: Confine file operations to the active repository root or register parent directory in trusted roots.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Restrict tool scope to the current project or open the multi-root workspace file.

4. **Config Surface Write Block (Agent Modifying Rules / Settings)**:
   ```
   [CONFIG-SURFACE-BLOCK] Automated Modification of Agent Rules Blocked.
   Reason: AI agent attempted to edit .bob/rules, AGENTS.md, or mcp.json.
   Next Step: Rule and configuration files must be edited directly by the human developer.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Make rule or configuration modifications manually in your editor.

5. **Unvetted MCP Server Block**:
   ```
   [MCP-SECURITY-BLOCK] MCP Server Not in Enterprise Allowlist.
   Reason: Requested MCP server 'custom-stdio-tool' is not in the managed mcp.json allowlist.
   Next Step: Request MCP server vetting through your security platform team.
   Reference: See docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Submit an MCP vetting request or use native built-in tools.

---

## 4. Exceptions & Approval Procedures {#exceptions}

### Resolving DLP False Positives
If a legitimate variable, hash, or code identifier triggers a DLP block:
1. **Verification**: Confirm the string contains no real sensitive customer data or credentials.
2. **Exception Request**: Submit an issue or PR to update `hooks/patterns.json` with a refined negative lookahead or exception regex.
3. **Turnaround SLA**: Security Platform Team reviews pattern tuning requests within **4 business hours**.

### Multi-Root Workspaces, Monorepos & Worktrees
To authorize Bob to access multiple project roots:
1. **Bob IDE**: Open the project via a `.code-workspace` file containing all repository folders.
2. **Bob Shell**: Run `/permissions` in Bob Shell and select **Trust parent folder** (`TRUST_PARENT`) for the monorepo root.

### Enabling `AGENTS.md` and Rules for a Trusted Team Repository
To enable `AGENTS.md` and custom rules for an approved enterprise project:
1. **IDE Folder Trust**: Ensure the repository folder is marked as **Trusted** in the Bob IDE Trust Dialog.
2. **Submit Request**: Open a PR to the team's Ansible inventory or submit an MDM profile ticket setting:
   ```yaml
   bob_hardening_enable_agent_rules: true
   ```
3. **Blast Radius Disclosure**: Note that setting `bob_hardening_enable_agent_rules: true` enables agent rule loading host-wide for trusted repositories on that endpoint. Untrusted folders continue to suppress rules automatically via Folder Trust.
4. **Approval Owner & SLA**: Platform Engineering / Security Lead. Turnaround SLA: **1 business day**.

### Adding Dependencies via Package Managers
When adding dependencies (e.g. `npm install`, `pip install`, `mvn dependency:resolve`), Bob Shell command execution prompts for explicit approval. If the command sandbox is enabled (`--sandbox`), ensure target package registries are configured in your organization's network allowlist.

### Non-Interactive `bob run` in CI/CD Pipelines
When running Bob Shell non-interactively in automated pipelines:
1. Pass `--disable-tool-groups edit,mcp` for read-only audit pipelines.
2. Ensure `security.folderTrust.enabled: true` is configured in `~/.bob/settings/settings.json`.
3. Pre-seed `~/.bob/trustedFolders.json` with `TRUST_PARENT` entries for workspace roots and `DONT_TRUST` for third-party cloned repositories.

---

## 5. Performance & Approval Expectations (Target Budgets)

The following metrics represent target performance budgets to be empirically calibrated and measured in Task 10:

| Metric | Target Budget | Enforcement Mechanism |
|---|---|---|
| **In-Workspace Read Approvals** | **0 additional prompts** | `approval.allowed_permissions: ["read", "todo"]` |
| **File Edit Approvals** | **1 prompt per edit set** | `DisabledAutoApprovalGroups: edit` |
| **Command Execution Approvals** | **1 prompt per command** (0 for read-only git) | `DisabledAutoApprovalGroups: execute` |
| **Prompt Hook Latency (p95)** | **<= 250 ms** | Optimized POSIX sh / ASCII PowerShell |
| **Tool Hook Latency (p95)** | **<= 500 ms** | Bounded file size scan & path resolution |
| **DLP False-Positive Rate** | **<= 1.0%** on developer corpus | Tuned regex patterns in `patterns.json` |
