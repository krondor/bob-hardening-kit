# IBM Bob Documentation Sources & Baseline Inventory

**Retrieval Date:** 2026-12-23  
**Evaluated Product Versions:**
- IBM Bob IDE: 2.4.0 (and 2.0.2–2.3.0 baseline)
- IBM Bob Shell: 2.2.0 (and 2.0.1–2.1.0 baseline)
- IBM Bob Self-Hosted Backend: 2.0.0

---

## 1. Official Documentation Index

The following table documents every official IBM Bob documentation topic referenced in the design, configuration, and verification of the Bob Hardening Kit.

| Topic / Feature Area | Documentation URL / Path | Key Documented Capabilities & Constraints | Evidence Level |
|---|---|---|---|
| **Enterprise Group Policies** | `https://bob.ibm.com/docs/ide/security/group-policies` | Policy locations (`/etc/bob/policy.json`, Registry `Software\Policies\IBM\Bob`, MDM `com.ibm.bob`). Supported policies: `DisabledAutoApprovalGroups`, `EnforcedHooks`, `ExcludePayloadFromTelemetry`, `UpdateMode`, `GatewayUrl`. Additional changelog entries: `EnableSandbox` (IDE 2.4.0), `EnableTelemetry` (IDE 2.3.0), `OtelConfiguration` (IDE 2.3.0), `RequiredExtensions` (IDE 2.2.0), `AllowedExtensions` (IDE 2.2.0), `ExtensionsAutoUpdate` (IDE 2.2.0). Windows checks HKLM first, falls back to HKCU. States policies supported by Bob IDE only. | `documented` |
| **IDE Lifecycle Hooks** | `https://bob.ibm.com/docs/ide/configuration/lifecycle-hooks` | Hook events (`SessionStart`, `UserPromptSubmit`, `PreToolUse`, `PostToolUse`, `PreCompact`, `PostCompact`, `Stop`). Schema, stdin/stdout formats, exit codes (0=allow, 2=block for submit/pre-tool/pre-compact, other=fail-open). Default timeout: 10s. Handlers: `command`, `http`. | `documented` |
| **Shell Lifecycle Hooks** | `https://bob.ibm.com/docs/shell/configuration/lifecycle-hooks` | Same 7 core hook events and exit code semantics. Notes `EnforcedHooks` link under Group Policies. | `documented` |
| **Shell Approval Settings** | `https://bob.ibm.com/docs/shell/configuration/approval-settings` | `approval` schema in `~/.bob/settings/settings.json`. Keys: `allowed_permissions`, `permissionOptions` (`enableOutsideWorkspace` for `read`), `allowedExecutors` for `execute_command` (approvedCommands, deniedCommands). | `documented` |
| **Auto-Approving Actions (IDE & Shell)** | `https://bob.ibm.com/docs/ide/features/auto-approving-actions`, `https://bob.ibm.com/docs/shell/features/auto-approving-actions` | Permission group IDs: `read`, `edit`, `execute`, `mcp`, `skill`, `todo`, `subtask`, `subagent`, `mode`. Danger warning for `execute`. Task-level vs global settings. | `documented` |
| **Trusted Folders (Shell)** | `https://bob.ibm.com/docs/shell/security/trusted-folders` | Folder trust mechanism, `~/.bob/trustedFolders.json` (`TRUST_PARENT`, `DONT_TRUST`). Restricted safe mode blocks project `.bob/settings.json`, auto-approval, MCP, custom modes, skills, subagents, and `AGENTS.md`. Setting: `security.folderTrust.enabled: true` (disabled by default!). Non-interactive flags: `--trust`, `--auto-approve`. | `documented` |
| **Workspace Trust (IDE)** | `https://bob.ibm.com/docs/ide/security/workspace-trust` | IDE folder trust dialog and restrictions in untrusted safe mode. | `documented` |
| **Security Guidance** | `https://bob.ibm.com/docs/shell/security/bob-security-guidance`, `https://bob.ibm.com/docs/ide/security/bob-security-guidance` | Best practices for `.bobignore`, trusted folders, auto-approval risks, and command execution limits. | `documented` |
| **Tools & Tool Groups** | `https://bob.ibm.com/docs/ide/core-concepts/tools`, `https://bob.ibm.com/docs/shell/core-concepts/tools` | Tool categories: Read (`read_file`, `glob`, `grep`, `list_files`, `GetSymbolsOverview`, `FindSymbol`, `FindReferencingSymbols`), Write (`write_file`, `apply_diff`, `insert_content`, `search_and_replace`), Command (`execute_command`), Question (`ask_followup_question`), Subtask (`start_subtask`). CLI flags: `--disable-tool-groups`, `--disable-mcp`. | `documented` |
| **Ignoring Files (.bobignore)** | `https://bob.ibm.com/docs/ide/configuration/bobignore`, `https://bob.ibm.com/docs/shell/configuration/ignoring-files` | `.gitignore` syntax. Blocks read and write tools. Does NOT filter arbitrary shell commands in `execute_command`. Re-read every ~30s. | `documented` |
| **Custom Modes (IDE)** | `https://bob.ibm.com/docs/ide/configuration/custom-modes` | Custom modes schema (`customModes`), slug, roleDefinition, groups. Precedence: Project (`.bob/custom_modes.yaml`) > Global (`~/.bob/settings/custom_modes.yaml`) > Defaults. | `documented` |
| **Custom Modes (Shell)** | `https://bob.ibm.com/docs/shell/configuration/custom-modes-bobshell` | Shell mode precedence: Built-in > Global (`~/.bob/settings/custom_modes.yaml`) > Project (`.bob/custom_modes.yaml`). (Direct conflict with IDE precedence documentation). | `documented` |
| **Custom Rules & AGENTS.md** | `https://bob.ibm.com/docs/ide/configuration/rules`, `https://bob.ibm.com/docs/shell/configuration/bobshell-custom-rules` | Rules paths: `~/.bob/rules/`, `.bob/rules/`, `.bob/rules-<mode>/`. Root `AGENTS.md`. Setting keys: `"bob-code.useAgentRules": false` (IDE), `"bob-shell.useAgentRules": false` (Shell). | `documented` |
| **Subagents & Personas** | `https://bob.ibm.com/docs/ide/features/subagents`, `https://bob.ibm.com/docs/shell/features/subagents`, `ide/configuration/agent-personas`, `shell/configuration/agent-personas` | Subagent isolated context; personas loaded from `.bob/agents/` and `~/.bob/agents/`. | `documented` |
| **Slash Commands** | `https://bob.ibm.com/docs/ide/features/slash-commands`, `https://bob.ibm.com/docs/shell/features/slash-commands` | Markdown command files in `.bob/commands/` and `~/.bob/commands/`. | `documented` |
| **Skills** | `https://bob.ibm.com/docs/ide/features/skills`, `https://bob.ibm.com/docs/shell/features/skills` | `SKILL.md` in `.bob/skills/<name>/` and `~/.bob/skills/<name>/`. Project takes precedence over global. Approval group: `skill`. | `documented` |
| **Model Context Protocol (MCP)** | `https://bob.ibm.com/docs/shell/configuration/mcp/mcp-bobshell`, `ide/configuration/mcp/mcp-in-bob`, `mcp-oauth` | Stdio and Streamable HTTP transports. Config paths: `~/.bob/settings/mcp.json`, `.bob/mcp.json`. Keys: `command`, `args`, `env`, `cwd`, `alwaysAllow`, `disabled`. Project takes precedence. | `documented` |
| **Changelogs (IDE & Shell)** | `https://bob.ibm.com/docs/ide/changelog`, `https://bob.ibm.com/docs/shell/changelog` | Releases: IDE 2.4.0 (`EnableSandbox` Preview), 2.3.0 (`OtelConfiguration`, `EnableTelemetry`, `Notification`, `PermissionRequest`, `PermissionResolved`), 2.2.0 (`RequiredExtensions`, `AllowedExtensions`, `ExtensionsAutoUpdate`). Shell 2.0.2 (`EnforcedHooks` support claim), 2.0.1 (policy-watcher), 2.1.0 (`bob run` command-security flag requirement). | `documented` |

---

## 2. Documented Conflicts & Ambiguities

During Task 0a research, the following discrepancies were identified in the official documentation:

1. **Policy Support Scope**:
   - `ide/security/group-policies` states: *"Enterprise policies are currently supported by Bob IDE only."*
   - `shell/configuration/lifecycle-hooks` and Shell changelog 2.0.2 cite `EnforcedHooks` support in Bob Shell.
   - *Status:* Classified as `unverified` for Bob Shell policy enforcement until Task 0b live lab testing. Hardening design must enforce Shell independently via managed settings and CLI options.
2. **Custom Mode Precedence**:
   - Bob IDE docs specify: Project (`.bob/custom_modes.yaml`) overrides Global (`~/.bob/settings/custom_modes.yaml`) overrides Defaults.
   - Bob Shell docs specify: Built-in modes override Global overrides Project modes.
   - *Status:* Documented conflict. Recorded in the control-surface inventory.
3. **Workspace Sandbox Setting Key**:
   - Bob IDE UI contains "Allow outside workspace tool requests" under Settings → Chat → Workspace sandbox. The exact JSON key name in VS Code / Bob settings is undocumented.
   - *Status:* Marked `unverified` key; compensating control is the `PreToolUse` workspace containment hook.
4. **Telemetry Payload Key (`ExcludePayloadFromTelemetry`)**:
   - Officially documented in the primary Group Policy reference table (`ide/security/group-policies`). Excludes user prompt and AI response content from vendor telemetry packets.
   - *Status:* `documented` and enabled (`true`) in the enterprise hardening baseline.
