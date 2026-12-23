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

| Canonical Policy Name | Type | Key Path (macOS / Linux / Windows) | Documented Semantics | Evidence Level (IDE / Shell) |
|---|---|---|---|---|
| `DisabledAutoApprovalGroups` | `string` (comma-separated) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Permanently disables auto-approval for listed group IDs (`read,edit,execute,mcp,skill,todo,subtask,subagent,mode`). UI toggles are locked. | `documented` / `unverified` |
| `EnforcedHooks` | `string` (JSON-encoded) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Administrator-enforced hooks matching hook schema. Run before user hooks; cannot be overridden. If absent, empty, or invalid JSON, silently ignored. | `documented` / `documented` |
| `UpdateMode` | `string` (`default`, `start`, `manual`, `none`) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Controls automatic update checking and installation. | `documented` / `unverified` |
| `GatewayUrl` | `string` (URL) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforces the gateway base URL used to reach backend services. | `documented` / `unverified` |
| `ExcludePayloadFromTelemetry` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | When `true`, excludes prompt and response payloads from telemetry. | `documented` / `unverified` |
| `EnableSandbox` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforces command sandbox for commands run by Bob. (Added in IDE 2.4.0 changelog). | `unverified` / `unverified` |
| `EnableTelemetry` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Master toggle for telemetry export (IDE 2.3.0 changelog). | `unverified` / `unverified` |
| `OtelConfiguration` | `string` / `object` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | OpenTelemetry collector endpoint and exporter configuration (IDE 2.3.0 changelog). | `unverified` / `unverified` |
| `RequiredExtensions` | `string` / `list` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforced list of required IDE extensions (IDE 2.2.0 changelog). | `unverified` / `unverified` |
| `AllowedExtensions` | `string` / `list` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Allowlist of permitted IDE extensions (IDE 2.2.0 changelog). | `unverified` / `unverified` |
| `DisabledToolGroups` | `string` (comma-separated) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Disables tool groups entirely. Semantics unverified. | `unverified` / `unverified` |

### Managed Settings (`~/.bob/settings/settings.json`)

| Canonical Key | Type | Default in Kit | Purpose | Evidence Level (IDE / Shell) |
|---|---|---|---|---|
| `approval.allowed_permissions` | `string[]` | `["read", "todo"]` | Tool groups permitted for auto-approval. | `documented` / `documented` |
| `approval.permissionOptions` | `object[]` | `[{"groupId": "read", "enableOutsideWorkspace": false}]` | Scopes `read` auto-approval to inside workspace only. | `unverified` / `documented` |
| `approval.allowedExecutors` | `object[]` | See below | Per-command prefix allow/deny rules for `execute_command`. | `unverified` / `documented` |
| `bob-code.useAgentRules` | `boolean` | `false` | Disables automatic loading of `AGENTS.md` and custom rules in Bob IDE. | `documented` / `documented` |
| `bob-shell.useAgentRules` | `boolean` | `false` | Disables automatic loading of `AGENTS.md` and custom rules in Bob Shell. | `documented` / `documented` |
| `security.folderTrust.enabled` | `boolean` | `true` | Enforces folder trust prompts in Bob Shell (disabled by default in upstream). | N/A / `documented` |

### `approval.allowedExecutors` Schema & Baseline Read-Only Commands

```json
{
  "approval": {
    "allowed_permissions": ["read", "todo"],
    "permissionOptions": [
      {
        "groupId": "read",
        "enableOutsideWorkspace": false
      }
    ],
    "allowedExecutors": [
      {
        "toolId": "execute_command",
        "approvedCommands": [
          "git status",
          "git diff",
          "git log",
          "git rev-parse",
          "git show"
        ],
        "deniedCommands": [
          "rm",
          "sudo",
          "curl",
          "wget"
        ]
      }
    ]
  }
}
```

---

## 3. Hook Payload Fields, Exit Codes, and Block-Message Contract

### Hook Events

| Hook Event | Trigger Point | Stdin Payload Schema | Blocking Behavior | Stdout Handling |
|---|---|---|---|---|
| `SessionStart` | Start of new session | `{"session_id": str, "cwd": str, "hook_event_name": "SessionStart", "source": "startup"\|"resume"\|"compact"}` | Non-blocking (exit 2 ignored) | Injected into context as session info |
| `UserPromptSubmit` | Before prompt sent to model | `{"session_id": str, "cwd": str, "hook_event_name": "UserPromptSubmit", "prompt": str}` | **Blocking** (exit `2`) | Injected into model context |
| `PreToolUse` | Before matched tool runs | `{"session_id": str, "cwd": str, "hook_event_name": "PreToolUse", "tool_name": str, "tool_input": obj, "tool_use_id": str}` | **Blocking** (exit `2` or JSON `deny`) | Optional JSON to deny or modify input |
| `PostToolUse` | After tool succeeds | `{"session_id": str, "cwd": str, "hook_event_name": "PostToolUse", "tool_name": str, "tool_input": obj, "tool_response": str, "tool_use_id": str}` | Non-blocking (exit 2 ignored) | Appended to tool result |
| `PreCompact` | Before context compaction | `{"session_id": str, "cwd": str, "hook_event_name": "PreCompact", "trigger": "manual"\|"auto", "custom_instructions": str\|null}` | **Blocking** (exit `2`) | Ignored |
| `PostCompact` | After context compaction | `{"session_id": str, "cwd": str, "hook_event_name": "PostCompact"}` | Non-blocking | Ignored |
| `Stop` | When agent stops | `{"session_id": str, "cwd": str, "hook_event_name": "Stop"}` | Non-blocking | Ignored |

### Exit Code Invariants
- `0`: Success / Allow action.
- `2`: Block / Deny action. (Applies to `UserPromptSubmit`, `PreToolUse`, `PreCompact`).
- Any other non-zero (`1`, `127`, timeout, crash): Non-blocking failure in Bob (logged and ignored — **fail-open**).

### Block-Message Contract (Bar 3 Developer Usability Invariant)
When a hook blocks an action (exit code `2`), it MUST write a structured, actionable block message to `stderr`:
1. **Rule Category**: State the matched category (e.g. `[DLP-PROMPT-BLOCK] Payment Card`, `[CONTAINMENT-BLOCK] Path Escape`).
2. **Clear Explanation**: State why the action was blocked without jargon.
3. **No Echoed Sensitive Data**: **NEVER** print, echo, or log the matched sensitive token, key, or PII value in stdout, stderr, or logs.
4. **Actionable Next Step**: State how to resolve or request an exception (e.g. `See docs/developer-guide.md#exceptions`).
5. **Stop-Retry Guidance**: Include the explicit directive: `Do not retry this request automatically.` so the AI model halts its turn rather than looping.

### Performance & Usability Budgets (Measurable Bar 3 Thresholds)
- **Prompt Hook Latency (`UserPromptSubmit`)**: p95 <= 250 ms.
- **Tool Hook Latency (`PreToolUse`)**: p95 <= 500 ms.
- **False-Positive Ceiling**: <= 1.0% on benign developer code corpus (UUIDs, test hashes, RFC domains, version strings).

---

## 4. Canonical Pattern File Specification

- **Canonical Path**: `hooks/patterns.json`.
- **Format**: JSON document containing rule categories, regex patterns, description, and severity.
- **Single Source of Truth**: Both POSIX `sh` (via `awk`/`grep`/JSON parser helper) and Windows PowerShell read this identical file.

---

## 5. Canonical Tool-Name Table

| Tool Name | Tool Group | Purpose / Category |
|---|---|---|
| `read_file` | `read` | Read contents of file (supports line ranges) |
| `glob` | `read` | Fast file pattern matching |
| `grep` | `read` | Fast regex content search |
| `list_files` | `read` | List files and directories in path |
| `GetSymbolsOverview` | `read` | Top-level symbols overview in file |
| `FindSymbol` | `read` | Look up code symbol by name path |
| `FindReferencingSymbols` | `read` | Find all references to a symbol |
| `office_read` | `read` | Read and inspect .docx, .xlsx, .pptx files |
| `write_file` | `edit` | Write new file or full overwrite |
| `apply_diff` | `edit` | Surgical search-and-replace diffs |
| `insert_content` | `edit` | Insert lines at line number |
| `search_and_replace` | `edit` | Targeted search and replace |
| `office_edit` | `edit` | Edit or create .docx, .xlsx, .pptx files |
| `execute_command` | `execute` | Execute CLI command in terminal/shell |
| `ask_followup_question` | (built-in) | Ask user clarification question |
| `start_subtask` | `subtask` | Create new subtask conversation |
| `switch_mode` | `mode` | Switch agent mode |
| `use_skill` | `skill` | Activate a skill |
| `update_todo_list` | `todo` | Update checklist of tasks |
| `web_fetch` | `browser` | Fetch public HTTP/HTTPS URL content |
| `spawn_subagent` | `subagent` | Spawn independent subagent |
| `mcp__<server>__<tool>` | `mcp` | MCP tool call |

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
- **SSNs / National IDs**: Standard invalid / test ranges (e.g. `000-12-3456`, `666-01-2345`, `900-01-2345`).
- **Payment Cards**: Luhn-valid test card numbers only (e.g. Visa `4111 1111 1111 1111`).
- **API Keys / Tokens**: `sk-test-SYNTHETIC-EXAMPLE-KEY-DO-NOT-USE-0000`, `bob_api_key_EXAMPLE_TEST_TOKEN`.
- **Private Keys**: Self-signed dummy certificates generated exclusively for unit tests with dummy base64.
- **Names / Orgs**: Fictional names only (`Alice Example`, `Bob Tester`, `Galaxium Travels`).
- **Secret Scanner Scope**: Fixtures and test directories are scoped in `.gitleaks.toml` with explicit allowlist paths.

---

## 8. Decision Log Convention

Architectural and policy decisions are recorded in `docs/decisions/` using the Architecture Decision Record (ADR) format:
- Filename format: `docs/decisions/NNN-short-title.md`.
- Required sections: `Status`, `Context`, `Decision`, `Consequences`, `Evidence Level`.
- Evidence Level in ADRs must cite specific documentation URLs and product versions.
