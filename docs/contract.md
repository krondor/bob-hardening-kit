# Bob Hardening Kit — Shared Contract

This document defines the canonical contract for all tasks, builders, and subagents in the Bob Hardening Kit. Every task, script, hook, role, and documentation artifact must adhere strictly to these definitions.

---

## 1. Evidence-Level Vocabulary

Every claim, policy, setting, and control in documentation, tables, and code comments must carry an explicit evidence level:

| Evidence Level | Definition | Usage Rules |
|---|---|---|
| `documented` | Explicitly stated in official IBM Bob documentation or changelog. | Must cite source doc URL and Bob version. |
| `observed` | Tested and verified working on a live Bob IDE or Bob Shell instance. | Must record test date, OS, Bob version, and pass/fail evidence. Windows must not be marked `observed` until live testing in lab. |
| `unverified` | Inferred, present in schema/changelog but undocumented in text, conflicting between docs, or not yet verified on live software. | Must state why it is unverified and what test is needed. |

---

## 2. Canonical Policy and Variable Names

### Enterprise Group Policies

> **Windows Registry Precedence Invariant:** Bob documentation references `Software\Policies\IBM\Bob`. To guarantee user-level immutability across managed endpoints, every enterprise policy MUST be explicitly defined in `HKLM\Software\Policies\IBM\Bob`. (Fallback behavior to `HKCU` is marked `unverified` pending Task 0b lab testing).

| Canonical Policy Name | Type | Key Path (macOS / Linux / Windows) | Documented Semantics | Evidence Level (IDE / Shell) |
|---|---|---|---|---|
| `DisabledAutoApprovalGroups` | `string` (comma-separated) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Permanently disables auto-approval for listed group IDs (`read,edit,execute,mcp,skill,todo,subtask,subagent,mode`). UI toggles are locked in IDE. | `documented` (IDE Group Policies) / `unverified` (Shell) |
| `EnforcedHooks` | `string` (JSON-encoded) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Administrator-enforced hooks matching hook schema. Run before user hooks; cannot be overridden. If absent, empty, or invalid JSON, silently ignored. | `documented` (IDE Group Policies) / `unverified` (Shell 2.0.2 changelog claim) |
| `ExcludePayloadFromTelemetry` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Strips prompt and response contents from vendor telemetry packets. Set to `true` in hardened baseline. | `documented` (IDE Group Policies) / `unverified` (Shell) |
| `UpdateMode` | `string` (`default`, `start`, `manual`, `none`) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Controls automatic update checking and installation. Hardened kit defaults to `none` (or `manual`). | `documented` (IDE Group Policies) / `unverified` (Shell) |
| `GatewayUrl` | `string` (URL) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforces the gateway base URL used to reach backend services. | `documented` (IDE Group Policies) / `unverified` (Shell) |
| `EnableSandbox` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforces command sandbox for commands run by Bob. | `unverified` (IDE 2.4.0 Changelog; unverified in live Group Policy table) |
| `EnableTelemetry` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Master toggle for telemetry export. Set to `false` to disable telemetry. | `unverified` (IDE 2.3.0 Changelog; unverified in live Group Policy table) |
| `OtelConfiguration` | `string` / `object` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | OpenTelemetry collector endpoint and exporter configuration. | `unverified` (IDE 2.3.0 Changelog; unverified in live Group Policy table) |
| `RequiredExtensions` | `string` / `list` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforced list of required IDE extensions. | `unverified` (IDE 2.2.0 Changelog; unverified in live Group Policy table) |
| `AllowedExtensions` | `string` / `list` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Allowlist of permitted IDE extensions. | `unverified` (IDE 2.2.0 Changelog; unverified in live Group Policy table) |
| `ExtensionsAutoUpdate` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Controls automatic extension updates. | `unverified` (IDE 2.2.0 Changelog; unverified in live Group Policy table) |
| `DisabledToolGroups` | `string` (comma-separated) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Disables tool groups entirely. Detailed IDE semantics unverified. | `unverified` / `unverified` |

### Managed Settings (`~/.bob/settings/settings.json`)

| Canonical Key | Type | Default in Kit | Purpose | Evidence Level (IDE / Shell) |
|---|---|---|---|---|
| `approval.allowed_permissions` | `string[]` | `["read", "todo"]` | Tool groups permitted for auto-approval. | `documented` / `documented` |
| `approval.permissionOptions` | `object[]` | `[{"groupId": "read", "enableOutsideWorkspace": false}]` | Scopes `read` auto-approval to inside workspace only. | `unverified` / `documented` |
| `approval.allowedExecutors` | `object[]` | Strict prefix list | Per-command prefix auto-approval rules for `execute_command`. Note: `deniedCommands` is advisory and does not prevent path/flag bypasses. | `unverified` / `documented` |
| `bob-code.useAgentRules` | `boolean` | `false` | Disables automatic loading of `AGENTS.md` and custom rules in Bob IDE. | `documented` / `documented` |
| `bob-shell.useAgentRules` | `boolean` | `false` | Disables automatic loading of `AGENTS.md` and custom rules in Bob Shell. | `documented` / `documented` |
| `security.folderTrust.enabled` | `boolean` | `true` | Enforces folder trust prompts in Bob Shell (disabled by default in upstream). | N/A / `documented` |

---

## 3. Hook Payload Fields, Exit Codes, and Block-Message Contract

### Hook Events & Stdin Schemas

| Hook Event | Trigger Point | Stdin Payload Schema | Blocking Behavior | Stdout Handling |
|---|---|---|---|---|
| `SessionStart` | Start of new session | `{"session_id": str, "cwd": str, "hook_event_name": "SessionStart", "source": "startup"\|"resume"\|"compact"}` | Non-blocking | Injected into context as session info |
| `UserPromptSubmit` | Before prompt sent to model | `{"session_id": str, "cwd": str, "hook_event_name": "UserPromptSubmit", "prompt": str}` | **Blocking** (exit `2`) | Injected into model context |
| `PreToolUse` | Before matched tool runs | `{"session_id": str, "cwd": str, "hook_event_name": "PreToolUse", "tool_name": str, "tool_input": obj, "tool_use_id": str}` | **Blocking** (exit `2` or JSON `deny`) | Optional JSON to deny or modify input |
| `PostToolUse` | After tool succeeds | `{"session_id": str, "cwd": str, "hook_event_name": "PostToolUse", "tool_name": str, "tool_input": obj, "tool_response": str, "tool_use_id": str}` | Non-blocking | Appended to tool result |
| `PreCompact` | Before context compaction | `{"session_id": str, "cwd": str, "hook_event_name": "PreCompact", "trigger": "manual"\|"auto", "custom_instructions": str\|null}` | **Blocking** (exit `2`) | Ignored |
| `PostCompact` | After context compaction | `{"session_id": str, "cwd": str, "hook_event_name": "PostCompact", "trigger": "manual"\|"auto", "compact_summary": str}` | Non-blocking | Ignored |
| `Stop` | When agent stops | `{"session_id": str, "cwd": str, "hook_event_name": "Stop", "last_assistant_message": str\|null}` | Non-blocking | Ignored |

*Note: Newer IDE events (`Notification`, `PermissionRequest`, `PermissionResolved`) documented in IDE 2.3.0 changelog are tracked as `unverified` and evaluated in Task 0b lab tests.*

### Exit Code Invariants & Timeout Limits
- `0`: Success / Allow action.
- `2`: Block / Deny action. (Supported by `UserPromptSubmit`, `PreToolUse`, `PreCompact`).
- Any other non-zero exit (`1`, `126`, `127`, timeout, `SIGKILL` crash): Non-blocking in Bob (logged and ignored — **fail-open**). Default hook execution timeout is **10 seconds**.
- **Fail-Closed Launcher Invariants & Timeout**: Enforced hooks in Group Policy MUST specify an explicit `timeout: 10` and use robust fail-closed launchers for POSIX and Windows that map any missing files, unreadable patterns, or non-zero scanner exits to code `2`:

```sh
# POSIX (macOS / Linux Enforced Hook Command)
sh -c 'S=/etc/bob/hooks/scanner.sh; P=/etc/bob/hooks/patterns.json; [ -x "$S" ] && [ -r "$P" ] || exit 2; "$S"; rc=$?; [ "$rc" -eq 0 ] && exit 0 || exit 2'
```

```cmd
:: Windows (Enforced Hook Command)
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "if (-not (Test-Path 'C:\ProgramData\IBM\Bob\hooks\scanner.ps1') -or -not (Test-Path 'C:\ProgramData\IBM\Bob\hooks\patterns.json')) { exit 2 }; & 'C:\ProgramData\IBM\Bob\hooks\scanner.ps1'; if ($LASTEXITCODE -ne 0) { exit 2 }"
```

**Signal & Timeout Invariant**: Uncatchable process terminations (`kill -9` / `SIGKILL`) or hook executions exceeding the 10-second timeout are terminated by Bob's process runner and inherently proceed (**fail-open** per vendor binary design). This structural vendor limitation is documented in the Residual Risk Register (RR-03) and compensated by configuration management drift remediation. All internal scanner scripts MUST trap catchable signals (`trap 'exit 2' INT TERM` in POSIX `sh` / `try { ... } catch { exit 2 }` in PowerShell) and run with `set -eu` to ensure unexpected script errors fail closed (exit `2`).

---

### 3.1 Audit Record Schema Contract

When lifecycle hooks process prompts or tool calls, structured audit log entries MUST be emitted to local append-only log storage (root-owned `/var/log/bob/audit.log` with mode `0640` and group `bob-audit`, local syslog/journald, or Windows Event Log `Application`). Audit records MUST adhere to the following schema:

```json
{
  "timestamp_utc": "2026-12-23T20:00:00.000Z",
  "event_type": "UserPromptSubmit",
  "hook_name": "prompt_scanner",
  "category": "dlp_prompt",
  "tool_name": null,
  "rule_id": "DLP-PROMPT-001",
  "decision": "BLOCK",
  "file_path_hash": null,
  "user": "developer_username",
  "pid": 12345
}
```

**Enumerated Decision Values**:
- `"ALLOW"`: Action passed all inspection rules.
- `"BLOCK"`: Action blocked by security rule (exit `2`).
- `"ERROR"`: Internal scanner parsing or exception error trapped and blocked (exit `2`).
- `"LAUNCHER_BLOCK"`: Script or pattern file missing or non-executable (exit `2`).

**Privacy Invariant**: Audit records MUST NEVER log raw prompt text, secret tokens, code content, or payment card numbers. Only rule IDs, categories, event types, timestamps, user identities, and decisions are recorded.

---

### 3.2 Scoped Exception Schema (`dlp.exceptions`)

Exceptions to DLP scanning MUST be scoped per project, team, or token pattern to avoid globally weakening baseline guardrails. Scoped exception entries in `hooks/patterns.json` MUST adhere to the following schema:

```json
{
  "rule_id": "DLP-PROMPT-001",
  "description": "Scoped exception for synthetic test suite mock API tokens",
  "path_glob": "tests/fixtures/**",
  "token_prefix": "sk-test-SYNTHETIC-",
  "ticket_id": "SEC-1042",
  "requester": "dev_username",
  "approved_by": "secops_lead",
  "created_utc": "2026-12-23T20:00:00.000Z",
  "expiry_utc": "2027-12-31T23:59:59.000Z"
}
```

### Block-Message Contract (Bar 3 Developer Usability Invariant)
When a hook blocks an action (exit code `2`), it MUST write a structured, actionable block message to `stderr`:
1. **Rule Category**: State the matched category (e.g. `[DLP-PROMPT-BLOCK] Payment Card`, `[CONTAINMENT-BLOCK] Path Escape`).
2. **Clear Explanation**: State why the action was blocked without jargon.
3. **No Echoed Sensitive Data**: **NEVER** print, echo, or log the matched sensitive token, key, or PII value in stdout, stderr, or logs.
4. **Actionable Next Step**: Direct the developer to [`docs/developer-guide.md#exceptions`](docs/developer-guide.md#exceptions).
5. **Stop-Retry Guidance**: Include the explicit directive: `Do not retry this request automatically.`

### Performance & Usability Budgets (Flat Bar 3 Ceiling)
- **Prompt Hook Latency (`UserPromptSubmit`)**: p95 <= 250 ms across all platforms.
- **Tool Hook Latency (`PreToolUse`)**: p95 <= 500 ms across all platforms.
- **False-Positive Ceiling**: <= 1.0% on benign developer code corpus (including UUIDs, test hashes, RFC domains, IP addresses, `example.com` emails, and tool payloads).

---

## 4. Canonical Pattern File Specification

- **Canonical Path**: `hooks/patterns.json`.
- **Format**: JSON document containing rule categories, regex patterns (POSIX ERE / .NET compatible, avoiding PCRE lookaheads), descriptions, and severity.
- **Single Source of Truth**: Both POSIX `sh` (via `awk`/`grep`) and Windows PowerShell read this identical file.

---

## 5. Canonical Tool-Name Table

| Tool Name | Tool Group | Purpose / Category | Source Grounding |
|---|---|---|---|
| `read_file` | `read` | Read contents of file (supports line ranges) | `ide/core-concepts/tools` |
| `glob` | `read` | Fast file pattern matching | `ide/core-concepts/tools` |
| `grep` | `read` | Fast regex content search | `ide/core-concepts/tools` |
| `list_files` | `read` | List files and directories in path | `ide/core-concepts/tools` |
| `GetSymbolsOverview` | `read` | Top-level symbols overview in file | `ide/core-concepts/tools` |
| `FindSymbol` | `read` | Look up code symbol by name path | `ide/core-concepts/tools` |
| `FindReferencingSymbols` | `read` | Find all references to a symbol | `ide/core-concepts/tools` |
| `office_read` | `read` | Read and inspect .docx, .xlsx, .pptx files | Document tool capability |
| `write_file` | `edit` | Write new file or full overwrite | `ide/core-concepts/tools` |
| `apply_diff` | `edit` | Surgical search-and-replace diffs | `ide/core-concepts/tools` |
| `insert_content` | `edit` | Insert lines at line number | `ide/core-concepts/tools` |
| `search_and_replace` | `edit` | Targeted search and replace | `ide/core-concepts/tools` |
| `office_edit` | `edit` | Edit or create .docx, .xlsx, .pptx files | Document tool capability |
| `execute_command` | `execute` | Execute CLI command in terminal/shell | `ide/core-concepts/tools` |
| `ask_followup_question` | (built-in) | Ask user clarification question | `shell/core-concepts/tools` |
| `start_subtask` | `subtask` | Create new subtask conversation | `ide/core-concepts/tools` |
| `switch_mode` | `mode` | Switch agent mode | `approval-settings` |
| `use_skill` | `skill` | Activate a skill | `shell/features/skills` |
| `update_todo_list` | `todo` | Update checklist of tasks | `approval-settings` |
| `web_fetch` | `browser` | Fetch public HTTP/HTTPS URL content | `shell/core-concepts/tools` |
| `spawn_subagent` | `subagent` | Spawn independent subagent | `shell/features/subagents` |
| `mcp__<server>__<tool>` | `mcp` | MCP tool call | `shell/configuration/mcp` |

---

## 6. Directory Ownership per Task

| Task | Primary Directory Ownership | Description |
|---|---|---|
| **Task 0** | `docs/reference/` | Sources, support matrix, research |
| **Task 1** | Root (`README.md`, `AGENTS.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CHANGELOG.md`, `CODE_OF_CONDUCT.md`), `.github/`, `tools/` (CI scripts), `docs/review/`, `docs/decisions/` | Scaffolding, contributor guidance, CI skeleton |
| **Task 2** | `policy/`, `platform/` | Policy definition, ADMX, mobileconfig, JSON |
| **Task 3** | `hooks/`, `fixtures/` | DLP scripts (POSIX `sh`, PowerShell), pattern files |
| **Task 4** | `shell/` | Shell settings fragment, wrapper, sandboxing |
| **Task 5** | `ansible/` | Ansible role `bob_hardening`, playbooks, Molecule |
| **Task 6** | `tools/` (audit & verify) | Audit and verification CLI tooling |
| **Task 7** | `docs/` | Architecture, operations, developer guide, install guides |
| **Task 8** | `hooks/` (boundary), `docs/` | Workspace containment hooks and docs |
| **Task 9** | `examples/` | Pattern stubs (sh, ps1, py, node) |
| **Task 10** | `fixtures/`, `tools/` (harnesses) | Test suites, replay corpus, drift injector |
| **Task 11** | `policy/`, `docs/` | Content and extension surface governance |

---

## 7. Synthetic-Data Convention

All fixtures, tests, documentation, examples, and logs MUST use strictly synthetic data:
- **Domains**: RFC 2606 / RFC 6761 reserved domains (`example.com`, `example.org`, `example.net`, `.test`, `.invalid`, `.example`, `.localhost`).
- **IP Addresses**: RFC 5737 (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`), RFC 3849 IPv6 (`2001:db8::/32`).
- **SSNs / National IDs**: Standard invalid / test ranges (`000-12-3456`, `666-01-2345`, `900-01-2345`).
- **Payment Cards**: Luhn-valid test card numbers only (Visa `4111 1111 1111 1111`).
- **API Keys / Tokens**: `sk-test-SYNTHETIC-EXAMPLE-KEY-DO-NOT-USE-0000`, `bob_api_key_EXAMPLE_TEST_TOKEN`.
- **Private Keys**: Self-signed dummy certificates generated exclusively for unit tests with dummy base64.
- **Names / Orgs**: Fictional names only (`Alice Example`, `Bob Tester`).
- **Secret Scanner Scope**: Fixtures and test directories are scoped in `.gitleaks.toml` with explicit allowlist paths.

---

## 8. Decision Log Convention

Architectural and policy decisions are recorded in `docs/decisions/` using the Architecture Decision Record (ADR) format:
- Filename format: `docs/decisions/NNN-short-title.md`.
- Required sections: `Status`, `Context`, `Decision`, `Consequences`, `Evidence Level`.
- Evidence Level in ADRs must cite specific documentation URLs and product versions.
