# Developer Guide: Working with Hardened IBM Bob

This guide explains what changes when your workstation is hardened with the IBM Bob Enterprise Hardening Kit, why each control is in place, and how to maintain high development velocity across your projects.

---

## 1. Summary: What Changes for You

| Capability | Unhardened Default | Hardened Enterprise Baseline | Why This Exists |
|---|---|---|---|
| **In-Workspace File Reading** | Interactive or auto-approved | **Auto-approved inside project workspace** | You can search, grep, read, and index files with zero friction inside your project root. |
| **Out-of-Workspace File Reading** | Prompts or reads silently | **Requires approval; unauthorized escapes blocked** | Reading outside workspace prompts for confirmation; sensitive unauthorized escapes (e.g. `~/.ssh`, `/etc`) are hard-blocked by containment hook. |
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
   Reference: See https://github.com/example/bob-hardening-kit/blob/main/docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Remove the secret from your prompt text. If this is a synthetic test token in a test suite, see [Resolving False Positives](#1-resolving-dlp-false-positives-category-1).

2. **Prompt DLP Block (Payment Card / National ID)**:
   ```
   [DLP-PROMPT-BLOCK] Payment Card Number Detected.
   Reason: Your prompt contains a number matching a Luhn-valid payment card pattern.
   Next Step: Replace test card numbers with dummy placeholder strings (e.g., CARD_NUMBER_PLACEHOLDER).
   Reference: See https://github.com/example/bob-hardening-kit/blob/main/docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Replace the card number with non-Luhn synthetic placeholders.

3. **Workspace Containment Block (Path Escape / Symlink Traversal)**:
   ```
   [CONTAINMENT-BLOCK] Path Traversal Outside Workspace Root.
   Reason: The tool requested access to /Users/example/.ssh/id_rsa, which is outside the active workspace.
   Next Step: Confine file operations to the active repository root or register parent directory in trusted roots.
   Reference: See https://github.com/example/bob-hardening-kit/blob/main/docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Restrict tool scope to the current project or open the multi-root workspace file.

4. **Config Surface Write Block (Agent Modifying Rules / Settings)**:
   ```
   [CONFIG-SURFACE-BLOCK] Automated Modification of Agent Rules Blocked.
   Reason: AI agent attempted to edit .bob/rules, AGENTS.md, or mcp.json.
   Next Step: Rule and configuration files must be edited directly by the human developer.
   Reference: See https://github.com/example/bob-hardening-kit/blob/main/docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Make rule or configuration modifications manually in your editor.

5. **Unvetted MCP Server Block**:
   ```
   [MCP-SECURITY-BLOCK] MCP Server Not in Enterprise Allowlist.
   Reason: Requested MCP server 'custom-stdio-tool' is not in the managed mcp.json allowlist.
   Next Step: Request MCP server vetting through your security platform team.
   Reference: See https://github.com/example/bob-hardening-kit/blob/main/docs/developer-guide.md#exceptions
   Directive: Do not retry this request automatically.
   ```
   *Action:* Submit an MCP vetting request or use native built-in tools.

---

## 4. Exceptions & Approval Procedures {#exceptions}

This section provides auditable, scoped exception procedures for each of the 5 categories of enterprise security blocks. To ensure developer agility without compromising fleet security, **exceptions are strictly scoped per-project, per-team, or per-token** so that global baseline protections are never weakened for everyone else.

### 1. Resolving DLP False Positives (Category 1)
If a legitimate code identifier, test hash, synthetic mock token, or documentation snippet triggers a `[DLP-PROMPT-BLOCK]` or tool-level DLP block:
1. **Verification**: Confirm that the blocked string contains no live production secrets, customer credentials, or real payment card numbers.
2. **Scoped Exception Request**: Open a ticket to SecOps with:
   - Target repository and path glob (e.g. `repo/tests/fixtures/**`).
   - Mock token prefix or synthetic format.
   - Business justification and expiration date (max 1 year).
3. **Schema Format**: Approved entries are added to `dlp.exceptions` in `hooks/patterns.json`:
   ```json
   {
     "rule_id": "DLP-PROMPT-001",
     "path_glob": "tests/fixtures/**",
     "token_prefix": "sk-test-SYNTHETIC-",
     "ticket_id": "SEC-1042",
     "requester": "developer_id",
     "approved_by": "secops_lead",
     "expiry_utc": "2027-12-31T23:59:59.000Z"
   }
   ```
4. **Emergency Bypass**: For emergency production hotfixes, contact SecOps on-call to deploy a time-bounded (24h) ticketed exception.
5. **Approval Owner & SLA**: Security Platform Team. Turnaround SLA: **4 business hours**.

### 2. Resolving Workspace Containment & Path Traversal Blocks (Category 2)
If a tool operation triggers `[CONTAINMENT-BLOCK]` when accessing legitimate build caches, monorepo siblings, or shared libraries:
1. **Monorepo / Multi-Root Workspaces (Project-Scoped)**:
   - **Bob IDE**: Open the project using a `.code-workspace` file that explicitly lists all relevant repository roots.
   - **Bob Shell**: Run `/permissions` in Bob Shell and select **Trust parent folder** (`TRUST_PARENT`) for the common project ancestor in `~/.bob/trustedFolders.json`. This grants access solely for that workspace hierarchy.
2. **Team Shared Build Roots**:
   - If tools must access an external directory (e.g. `/opt/shared/libs` or `/Volumes/BuildCache`), submit a ticket to add the normalized absolute path to `/etc/bob/hooks/allowed_roots.txt`.
   - Security will verify the target directory does not expose user credentials (`~/.ssh`, `~/.aws`, `~/.gnupg`) before adding.
3. **Approval Owner & SLA**: Workspace Architecture / Security Team. Turnaround SLA: **1 business day**.

### 3. Config Surface Write Blocks (`.bob/rules`, `AGENTS.md`, `mcp.json`) (Category 3)
If an automated tool triggers `[CONFIG-SURFACE-BLOCK]` when trying to edit instruction rules or configuration files:
1. **Human-Only Modification**: Automated agents are strictly forbidden from modifying agent rules or security configs to prevent self-escalation. Edit `.bob/rules`, `AGENTS.md`, or `mcp.json` directly as a human developer.
2. **Enabling `AGENTS.md` for a Trusted Team Project**:
   - Submit a PR to your team's Ansible host/group vars setting:
     ```yaml
     bob_hardening_enable_agent_rules: true
     ```
   - **Blast Radius & Audit**: Record Ticket ID and Project URL in the PR. Note that enabling this setting allows agent rules to be parsed for all trusted repositories on that endpoint. Untrusted folders continue to suppress rules via Folder Trust.
   - **Approval Owner & SLA**: Platform Engineering / Security Lead. Turnaround SLA: **1 business day**.

### 4. MCP Server Vetting & Allowlisting (Category 4)
If an invocation triggers `[MCP-SECURITY-BLOCK]` for an unmanaged or custom MCP server:
1. **Submission**: Submit an MCP Server Vetting Ticket detailing:
   - Server name, binary path/command or SSE URL, and publisher provenance.
   - Required tool definitions, resources, and ticket ID.
   - Network isolation requirements (offline stdio vs authenticated remote endpoint).
2. **Vetting Process**: The Security Platform Team reviews the transport mechanism, credential handling, and tool schemas.
3. **Distribution**: Approved servers are added to the centrally managed `mcp.json` template deployed via MDM/Ansible.
4. **Approval Owner & SLA**: Security Platform Team. Turnaround SLA: **2 business days**.

### 5. Custom Skills & Custom Modes Vetting (Category 5)
To add custom modes (`custom_modes.yaml`) or project skills (`SKILL.md`):
1. **Custom Modes**: Custom modes must not set `permissionGroup: bypass` or enable unvetted tool groups. Submit proposed `custom_modes.yaml` for review.
2. **Project Skills**: Skills placed in `.bob/skills/` or `~/.bob/skills/` must be vetted against prompt injection, unvetted URL fetching, and shell execution.
3. **Approval Owner & SLA**: DevEx / Security Platform Team. Turnaround SLA: **1 business day**.

### 6. Non-Interactive `bob run` in CI/CD Pipelines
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
