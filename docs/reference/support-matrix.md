# IBM Bob Hardening Support Matrix

This matrix documents the support status, enforcement points, and evidence levels for all Bob enterprise policies, managed settings, hooks, and control surfaces across Bob IDE and Bob Shell on macOS, Linux, and Windows.

**Evidence Levels:**
- `documented`: Formally documented in official IBM documentation or release changelog (with cited version).
- `observed`: Validated on live software in the test lab (with test date, OS, and version).
- `unverified`: Documented inconsistently, inferred from changelogs/samples, or pending live lab validation. (Note: All Windows and Bob Shell Group Policy entries remain `unverified` until live lab verification).

---

## 1. Enterprise Group Policies

Enterprise policies take precedence over user and workspace settings. On Windows, Bob checks `HKLM\Software\Policies\IBM\Bob` first; if a key is absent, it falls back to `HKCU`, so all enterprise policies must be deployed to `HKLM`.

| Policy Name | Target Value / Type | macOS (IDE) | macOS (Shell) | Linux (IDE) | Linux (Shell) | Windows (IDE) | Windows (Shell) | Notes & Evidence Level |
|---|---|---|---|---|---|---|---|---|
| `DisabledAutoApprovalGroups` | `string` (`"edit,execute,mcp,skill,subtask,subagent,mode"`) | `documented` | `unverified` | `documented` | `unverified` | `documented` | `unverified` | Disables auto-approval. UI toggles locked in IDE. Shell policy support unverified. |
| `EnforcedHooks` | `string` (JSON object) | `documented` | `unverified` | `documented` | `unverified` | `documented` | `unverified` | Injected admin hooks. Shell changelog 2.0.2 notes support, unverified live. |
| `UpdateMode` | `string` (`"none"` or `"manual"`) | `documented` | `unverified` | `documented` | `unverified` | `documented` | `unverified` | Disables automatic background updates. |
| `GatewayUrl` | `string` (URL) | `documented` | `unverified` | `documented` | `unverified` | `documented` | `unverified` | Enforces enterprise backend gateway. |
| `ExcludePayloadFromTelemetry` | `boolean` (`true`) | `documented` | `unverified` | `documented` | `unverified` | `documented` | `unverified` | Excludes prompt and response payloads from vendor telemetry. Documented in primary Group Policy table. |
| `EnableSandbox` | `boolean` (`true`) | `unverified` (IDE 2.4.0) | `unverified` | `unverified` (IDE 2.4.0) | `unverified` | `unverified` (IDE 2.4.0) | `unverified` | Enforces command sandbox. Changelog entry; unverified in live Group Policy table. |
| `EnableTelemetry` | `boolean` (`false`) | `unverified` (IDE 2.3.0) | `unverified` | `unverified` (IDE 2.3.0) | `unverified` | `unverified` (IDE 2.3.0) | `unverified` | Master toggle to disable telemetry. Changelog entry; unverified in live Group Policy table. |
| `OtelConfiguration` | `string` / `object` | `unverified` (IDE 2.3.0) | `unverified` | `unverified` (IDE 2.3.0) | `unverified` | `unverified` (IDE 2.3.0) | `unverified` | OpenTelemetry collector endpoint configuration. Changelog entry; unverified in live Group Policy table. |
| `RequiredExtensions` | `string` / `list` | `unverified` (IDE 2.2.0) | `unverified` | `unverified` (IDE 2.2.0) | `unverified` | `unverified` (IDE 2.2.0) | `unverified` | Enforces required IDE extensions. Changelog entry; unverified in live Group Policy table. |
| `AllowedExtensions` | `string` / `list` | `unverified` (IDE 2.2.0) | `unverified` | `unverified` (IDE 2.2.0) | `unverified` | `unverified` (IDE 2.2.0) | `unverified` | Extension allowlist. Changelog entry; unverified in live Group Policy table. |
| `ExtensionsAutoUpdate` | `boolean` (`false`) | `unverified` (IDE 2.2.0) | `unverified` | `unverified` (IDE 2.2.0) | `unverified` | `unverified` (IDE 2.2.0) | `unverified` | Disables automatic extension updating. Changelog entry; unverified in live Group Policy table. |
| `DisabledToolGroups` | `string` | `unverified` | `unverified` | `unverified` | `unverified` | `unverified` | `unverified` | Search index lists key; detailed semantics unverified. |

---

## 2. Managed User Settings (`~/.bob/settings/settings.json`)

Managed by configuration management (Ansible / Intune / Jamf) with continuous scheduled drift remediation.

| Setting Key | Hardened Value | macOS (IDE) | macOS (Shell) | Linux (IDE) | Linux (Shell) | Windows (IDE) | Windows (Shell) | Notes & Evidence Level |
|---|---|---|---|---|---|---|---|---|
| `approval.allowed_permissions` | `["read", "todo"]` | `documented` | `documented` | `documented` | `documented` | `documented` | `documented` | Shared file between IDE and Shell. |
| `approval.permissionOptions` | `[{"groupId": "read", "enableOutsideWorkspace": false}]` | `unverified` | `documented` | `unverified` | `documented` | `unverified` | `documented` | Scopes `read` auto-approval to workspace. IDE support unverified. |
| `approval.allowedExecutors` | Strict prefix list | `unverified` | `documented` | `unverified` | `documented` | `unverified` | `documented` | Per-command prefix allow rules for `execute_command`. `deniedCommands` is advisory. |
| `bob-code.useAgentRules` | `false` | `documented` | `documented` | `documented` | `documented` | `documented` | `documented` | Disables automatic loading of `AGENTS.md` in Bob IDE. |
| `bob-shell.useAgentRules` | `false` | `documented` | `documented` | `documented` | `documented` | `documented` | `documented` | Disables automatic loading of `AGENTS.md` in Bob Shell. |
| `security.folderTrust.enabled` | `true` | N/A (IDE has workspace trust) | `documented` | N/A | `documented` | N/A | `documented` | Enables folder trust prompts in Bob Shell (off by default). |

---

## 3. Lifecycle Hooks Matrix

| Hook Name | Stdin Schema Verified | Blocking Exit Code 2 | Fail-Open on Error/Timeout | macOS | Linux | Windows | Notes |
|---|---|---|---|---|---|---|---|
| `SessionStart` | `documented` | No | Yes | `documented` | `documented` | `documented` | Injects session context. Non-blocking. |
| `UserPromptSubmit` | `documented` | **Yes** | Yes (fail-open) | `documented` | `documented` | `documented` | Scans user typed prompt for sensitive data/DLP. |
| `PreToolUse` | `documented` | **Yes** (or JSON `deny`) | Yes (fail-open) | `documented` | `documented` | `documented` | Inspects tool inputs; blocks out-of-workspace paths and PII reads. |
| `PostToolUse` | `documented` | No | Yes | `documented` | `documented` | `documented` | Audits completed tool runs. |
| `PreCompact` | `documented` | **Yes** | Yes | `documented` | `documented` | `documented` | Blocks context compaction if invariants fail. |
| `PostCompact` | `documented` | No | Yes | `documented` | `documented` | `documented` | Payload includes `trigger` and `compact_summary`. |
| `Stop` | `documented` | No | Yes | `documented` | `documented` | `documented` | Payload includes `last_assistant_message`. |
| `Notification` | `unverified` (IDE 2.3.0) | No | Yes | `unverified` | `unverified` | `unverified` | Notification event handler. |
| `PermissionRequest` | `unverified` (IDE 2.3.0) | `unverified` | Yes | `unverified` | `unverified` | `unverified` | Evaluated in Task 0b lab test for auto-approval interaction. |
| `PermissionResolved` | `unverified` (IDE 2.3.0) | No | Yes | `unverified` | `unverified` | `unverified` | Evaluated in Task 0b lab test. |

---

## 4. Control Surfaces & Content Governance

| Control Surface | Location (Global / Project) | IDE Handling | Shell Handling | Governance Mechanism | Evidence Level |
|---|---|---|---|---|---|
| **`.bobignore`** | `~/.bob/.bobignore` / `.bobignore` | Filters file tools; does not filter arbitrary shell commands. | Filters file tools; does not filter arbitrary shell commands. | Managed file deployed by config management; drift-reverted. | `documented` |
| **`AGENTS.md`** | Root `AGENTS.md`, `.bob/rules-<mode>/AGENTS.md` | Loaded automatically unless `bob-code.useAgentRules: false`. | Loaded automatically unless `bob-shell.useAgentRules: false`. | Disabled by default in kit settings; user-toggleable per team. | `documented` |
| **Custom Rules** | `~/.bob/rules/`, `.bob/rules/` | Global + workspace rules combined. Workspace overrides global. | Same combination rules. | Managed global rules; untrusted folders block workspace rules. | `documented` |
| **Custom Modes** | `~/.bob/settings/custom_modes.yaml`, `.bob/custom_modes.yaml` | Project > Global > Defaults. | Built-in > Global > Project (precedence conflict!). | Managed global file; project modes blocked in untrusted folders. | `documented` (conflict documented) |
| **Skills** | `~/.bob/skills/<name>/SKILL.md`, `.bob/skills/<name>/SKILL.md` | Project overrides global. Approval group: `skill`. | Project overrides global. Approval group: `skill`. | `DisabledAutoApprovalGroups: skill`; managed global skills. | `documented` |
| **Personas / Agents** | `~/.bob/agents/`, `.bob/agents/` | Loaded when subagent spawns. | Loaded when subagent spawns. | `DisabledAutoApprovalGroups: subagent`. | `documented` |
| **Slash Commands** | `~/.bob/commands/*.md`, `.bob/commands/*.md` | Markdown files mapped to `/command`. | Markdown files mapped to `/command`. | Managed global commands; project commands blocked if untrusted. | `documented` |
| **MCP Servers** | `~/.bob/settings/mcp.json`, `.bob/mcp.json` | Project overrides global. Supports Stdio & HTTP. | Project overrides global. `alwaysAllow` auto-approves. | `DisabledAutoApprovalGroups: mcp`; managed global mcp.json. | `documented` |
| **Trusted Folders** | `~/.bob/trustedFolders.json` | VS Code Workspace Trust. | Interactive trust dialog saved to JSON store. | `security.folderTrust.enabled: true` enforced; pre-seeded trust store. | `documented` |
| **Shell CLI Flags** | Command line invocation | N/A | `--sandbox`, `--command-security`, `--disable-tool-groups`, `--disable-mcp`. | Wrapper script enforces flags (`bob` wrapper in Task 4). | `documented` |

---

## 5. Summary of Unverified Items (Pending Task 0b Lab Verification)

1. Bob Shell adherence to `/etc/bob/policy.json`, Windows Registry `HKLM`, and macOS Managed Preferences.
2. `approval.permissionOptions` support in Bob IDE (documented for Shell).
3. Exact ADMX / mobileconfig schema keys and data types for IDE 2.2.0–2.4.0 policies (`EnableSandbox`, `EnableTelemetry`, `OtelConfiguration`, `RequiredExtensions`, `AllowedExtensions`, `ExtensionsAutoUpdate`, `DisabledToolGroups`).
4. Settings key for IDE "Allow outside workspace tool requests" UI toggle.
5. Windows PowerShell execution behavior under `EnforcedHooks` (execution policy, quoting through `cmd /c`).
6. Interaction between `PermissionRequest` hooks (IDE 2.3.0) and `DisabledAutoApprovalGroups`.
