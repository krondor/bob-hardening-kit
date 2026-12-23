# Bob Hardening Kit — Shared Contract

This document defines the canonical contract for all tasks, builders, and subagents in the Bob Hardening Kit. Every task and artifact must adhere to these definitions to ensure consistency across parallel workstreams.

---

## 1. Evidence-Level Vocabulary

Every claim, policy, setting, and control in documentation, tables, and code comments must carry an explicit evidence level:

| Evidence Level | Definition | Usage Rules |
|---|---|---|
| `documented` | Explicitly stated in official IBM Bob documentation or changelog. | Must cite source doc/URL and Bob version. |
| `observed` | Tested and verified working on a live Bob IDE or Bob Shell instance. | Must record test date, OS, Bob version, and pass/fail evidence. Windows must not be marked `observed` until live testing in lab. |
| `unverified` | Inferred, present in schema/changelog but undocumented in text, conflicting between docs, or not yet verified on live software. | Must state why it is unverified and what test is needed. |

---

## 2. Canonical Policy and Variable Names

### Enterprise Group Policies

| Canonical Policy Name | Type | Key Path (macOS / Linux / Windows) | Documented Semantics |
|---|---|---|---|
| `DisabledAutoApprovalGroups` | `string` (comma-separated) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Permanently disables auto-approval for listed group IDs (`read,edit,execute,mcp,skill,todo,subtask,subagent,mode`). UI toggles are locked. |
| `EnforcedHooks` | `string` (JSON-encoded) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Administrator-enforced hooks matching hook schema. Run before user hooks; cannot be overridden. If absent, empty, or invalid JSON, silently ignored. |
| `UpdateMode` | `string` (`default`, `start`, `manual`, `none`) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Controls automatic update checking and installation. |
| `GatewayUrl` | `string` (URL) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforces the gateway base URL used to reach backend services. |
| `ExcludePayloadFromTelemetry` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | When `true`, excludes prompt and response payloads from telemetry. |
| `EnableSandbox` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforces command sandbox for commands run by Bob. (`unverified` for exact schema key until verified against ADMX/mobileconfig sample). |
| `EnableTelemetry` | `boolean` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Master toggle for telemetry export (`unverified` exact key). |
| `OtelConfiguration` | `string` / `object` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | OpenTelemetry collector endpoint and exporter configuration (`unverified` exact key). |
| `RequiredExtensions` | `string` / `list` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Enforced list of required IDE extensions (`unverified` exact key). |
| `AllowedExtensions` | `string` / `list` | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Allowlist of permitted IDE extensions (`unverified` exact key). |
| `DisabledToolGroups` | `string` (comma-separated) | `com.ibm.bob` / `/etc/bob/policy.json` / `HKLM\Software\Policies\IBM\Bob` | Disables tool groups entirely (`unverified` semantics on IDE). |

### Managed Settings (`~/.bob/settings/settings.json`)

| Canonical Key | Type | Default in Kit | Purpose |
|---|---|---|---|
| `approval.allowed_permissions` | `string[]` | `["read", "todo"]` | Tool groups permitted for auto-approval. |
| `approval.permissionOptions` | `object[]` | `[{"groupId": "read", "enableOutsideWorkspace": false}]` | Scopes `read` auto-approval to inside workspace only. |
| `approval.allowedExecutors` | `object[]` | `[]` (empty or strict prefix allowlist) | Per-command auto-approval allow/deny list for `execute_command`. |
| `bob-code.useAgentRules` | `boolean` | `false` | Disables automatic loading of `AGENTS.md` and custom rules in Bob IDE. |
| `bob-shell.useAgentRules` | `boolean` | `false` | Disables automatic loading of `AGENTS.md` and custom rules in Bob Shell. |
| `security.folderTrust.enabled` | `boolean` | `true` | Enforces folder trust prompts in Bob Shell. |

---

## 3. Hook Payload Fields and Exit Codes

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

### Exit Code Rules

- `0`: Success / Allow action.
- `2`: Block / Deny action. (Applies to `UserPromptSubmit`, `PreToolUse`, `PreCompact`).
- Any other non-zero (e.g. `1`, `127`, timeout, crash): Non-blocking failure in Bob (logged and ignored — **fail-open**).
- **Kit Design Rule**: Hook scripts must handle internal errors cleanly and exit `2` if a security invariant fails (fail-closed launcher), while recognizing that Bob itself fails open if the script binary is missing or killed.

---

## 4. Canonical Tool-Name Table

| Tool Name | Tool Group | Purpose / Category |
|---|---|---|
| `read_file` | `read` | Read contents of file (supports line ranges) |
| `glob` | `read` | Fast file pattern matching |
| `grep` | `read` | Fast regex content search |
| `list_files` | `read` | List files and directories in path |
| `GetSymbolsOverview` | `read` | Top-level symbols overview in file |
| `FindSymbol` | `read` | Look up code symbol by name path |
| `FindReferencingSymbols` | `read` | Find all references to a symbol |
| `write_file` | `edit` | Write new file or full overwrite |
| `apply_diff` | `edit` | Surgical search-and-replace diffs |
| `insert_content` | `edit` | Insert lines at line number |
| `search_and_replace` | `edit` | Targeted search and replace |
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

## 5. Directory Ownership per Task

| Task | Primary Directory Ownership | Description |
|---|---|---|
| **Task 0** | `docs/reference/` | Sources, support matrix, research |
| **Task 1** | Root (`README.md`, `AGENTS.md`, `CONTRIBUTING.md`, `SECURITY.md`, `CHANGELOG.md`, `CODE_OF_CONDUCT.md`), `.github/`, `tools/` (CI scripts), `docs/review/`, `docs/decisions/` | Scaffolding, contributor guidance, CI skeleton |
| **Task 2** | `policy/`, `platform/` | Policy definition, ADMX, mobileconfig, JSON |
| **Task 3** | `hooks/`, `fixtures/` | DLP scripts (POSIX `sh`, PowerShell), pattern files |
| **Task 4** | `shell/` | Shell settings fragment, wrapper, sandboxing |
| **Task 5** | `ansible/` | Ansible role `bob_hardening`, playbooks, Molecule |
| **Task 6** | `tools/` (audit & verify) | Audit and verification CLI tooling |
| **Task 7** | `docs/` | Architecture, operations, installation guides |
| **Task 8** | `hooks/` (boundary), `docs/` | Workspace containment hooks and docs |
| **Task 9** | `examples/` | Pattern stubs (sh, ps1, py, node) |
| **Task 10** | `fixtures/`, `tools/` (harnesses) | Test suites, replay corpus, drift injector |
| **Task 11** | `policy/`, `docs/` | Content and extension surface governance |

---

## 6. Synthetic-Data Convention

All fixtures, tests, documentation, examples, and logs MUST use strictly synthetic data:
- **Domains**: RFC 2606 / RFC 6761 reserved domains (`example.com`, `example.org`, `example.net`, `.test`, `.invalid`, `.example`, `.localhost`).
- **IP Addresses**: RFC 5737 (`192.0.2.0/24`, `198.51.100.0/24`, `203.0.113.0/24`), RFC 3849 IPv6 (`2001:db8::/32`).
- **SSNs / National IDs**: Standard invalid / test ranges (e.g. `000-12-3456`, `666-01-2345`, `900-01-2345`).
- **Payment Cards**: Standard Luhn-valid test card numbers (e.g. Visa `4000 0000 0000 0000`, `4111 1111 1111 1111`).
- **API Keys / Tokens**: `sk-test-SYNTHETIC-EXAMPLE-KEY-DO-NOT-USE-0000`, `bob_api_key_EXAMPLE_TEST_TOKEN`.
- **Private Keys**: Self-signed dummy certificates generated exclusively for unit tests, containing "SYNTHETIC TEST KEY".
- **Names / Orgs**: Fictional names only (e.g. `Alice Example`, `Bob Tester`, `Galaxium Travels`).
- **Secret Scanner Allowlist**: Fixture paths (`fixtures/**`) are configured in `.gitleaks.toml` or secret scanners with allow-rules for synthetic formats so tests do not fail scans.

---

## 7. Decision Log Convention

Architectural and policy decisions are recorded in `docs/decisions/` using the Architecture Decision Record (ADR) format:
- Filename format: `docs/decisions/NNN-short-title.md` (e.g., `001-hook-runtime-selection.md`).
- Required sections: `Status`, `Context`, `Decision`, `Consequences`, `Evidence Level`.
