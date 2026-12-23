# Bob Hardening Kit — Implementation Plan

## Top-Level Overview

**Goal:** A version-controlled starter kit that lets security teams lock down IBM Bob (IDE and Shell) on Windows, Linux and macOS endpoints for sensitive enterprise use. It ships hardened defaults, clear documentation of how each control works and is enforced, and guidance for customizing it per environment.

**Scope**
- Bob IDE and Bob Shell, on Windows, Linux and macOS.
- Three control layers: (1) OS-level Group Policies (`EnforcedHooks`, `DisabledAutoApprovalGroups`, etc.); (2) managed `settings.json`; (3) DLP lifecycle hooks (`UserPromptSubmit`, `PreToolUse`).
- Ansible is the reference deployment and drift-remediation tool. Every control is also expressed as a plain artifact (JSON, plist, registry values, scripts) so Intune, Jamf, GPO, Puppet, Chef, Salt or similar can deploy the same content.
- Out of scope: a vendor-neutral DLP product, network egress controls, and Bob self-hosted gateway configuration. These are mentioned in docs as complements only.

**Approach**
- Documentation-first. Every control is traced to the current IBM Bob docs, and each claim is marked as documented, observed or unverified.
- Dependency-free hook scripts: POSIX `sh` + `grep` + `awk` on macOS and Linux, PowerShell on Windows. Both read one shared, customizable pattern file.
- Layered enforcement (decided with the user):
  - Policies are enforced by the OS-protected policy source, which users cannot edit.
  - Ansible always manages the user `~/.bob/settings/settings.json` and reverts drift on every run.
  - An optional OS-level lock on that file (immutable flag or deny ACL) is documented but off by default.
  - Shell inherits policies only if the verification task proves Shell honors them.

## Design Principles (grounded in current docs; re-verify during Task 0)

These findings shape the whole kit. Several differ from common assumptions, so they must be stated clearly in the docs.

1. **Policy scope is inconsistent in the docs.** The Group policies page says policies are "supported by Bob IDE only". The Bob Shell 2.0.2 changelog says `EnforcedHooks` works there, and the Shell 2.0.1 changelog mentions a "policy-watcher". Treat Shell policy support as unverified until Task 0 tests it, and design Shell hardening to work without it.
2. **`DisabledAutoApprovalGroups` is a comma-separated list of group IDs, not booleans.** Valid IDs are `read, edit, execute, mcp, skill, todo, subtask, subagent, mode`. It removes auto-approval only; users can still approve manually. It does not stop MCP queries or limit directory access.
3. **Blocking needs other controls.** `DisabledToolGroups` (listed on the live policy page, but its semantics are not in the docs I could read), `EnforcedHooks`, MCP configuration, `.bobignore` and OS permissions do the blocking. `.bobignore` and the workspace sandbox do not constrain arbitrary `execute_command` calls.
4. **Hooks are guardrails, not a sandbox.**
   - They run as the user, so root-owned scripts only protect the scripts from tampering.
   - Only exit code `2` (or a JSON `deny` from `PreToolUse`) blocks. A timeout, crash, missing script or any other non-zero exit lets the action proceed (fail-open).
   - `UserPromptSubmit` can only block or add context. It cannot rewrite or redact the prompt.
   - Command-text matching can be bypassed through scripts, aliases, absolute paths or encoding.
5. **PII coverage has structural limits.** `UserPromptSubmit` sees only the typed prompt. File and command content reaches the model through tools. The kit therefore adds a `PreToolUse` scanner on read-type tools that opens the target file and scans it. Output of `execute_command` and MCP calls cannot be scanned before it reaches the model. This must be documented.
6. **Policy plumbing details.**
   - Linux: `/etc/bob/policy.json`, root-owned, mode 644. An absent or malformed file silently disables all policies.
   - `EnforcedHooks` that is empty or invalid JSON is silently ignored.
   - Windows: `HKLM\Software\Policies\IBM\Bob` wins over `HKCU`. A policy missing from HKLM can be set by the user in HKCU, so set every enforced policy in HKLM.
   - macOS: managed preferences domain `com.ibm.bob`, delivered by an MDM configuration profile.
7. **The IDE and Shell share `~/.bob/settings/settings.json`** for `approval` and `hooks`. Global hooks always run. Workspace hooks (`.bob/settings.json`) are subject to folder or workspace trust, and Shell folder trust is disabled by default (`security.folderTrust.enabled`).
8. **Shell-specific controls:** `session.mcp`, `session.subagents`, `session.maxTurns`, `telemetry.*`, `--sandbox`, `--command-security`, `--disable-tool-groups`, `--disable-mcp`, and the `BOB_GATEWAY_URL` / `BOB_API_KEY` environment variables. Shell 2.1.0 notes that `bob run` skips the command-security check unless `--command-security` is passed. The `BOB_API_KEY` environment variable takes priority over an SSO session, which matters for identity controls.
9. **Workspace containment has no single hard switch; it is built from layers.**
   - `DisabledAutoApprovalGroups` is all-or-nothing per group, so it cannot make `read` auto-approve only inside the workspace. That scoping lives in `settings.json`: `approval.permissionOptions` with `{"groupId": "read", "enableOutsideWorkspace": false}` (documented for Shell; the file is shared with the IDE). `read` is therefore left out of the policy list by design.
   - The IDE and Desktop have an "Allow outside workspace tool requests" setting (Settings → Chat → Workspace sandbox). Its settings.json key is not documented and must be found in Task 0. By default, outside-workspace file requests prompt for approval rather than being blocked.
   - File tools (read, edit and so on) do not run through the command sandbox. The command sandbox (IDE/Desktop `EnableSandbox` policy; Shell `--sandbox`) covers commands that Bob runs: writes limited to the workspace, `.env*` files and Bob credentials blocked, network limited to an allowlist (empty by default). Whether sandboxed commands can also *read* outside the workspace is unclear in the docs and must be tested.
   - `.bobignore` and the outside-workspace setting do not restrict arbitrary `execute_command` calls. Only the command sandbox or OS controls do.
   - A `PreToolUse` hook runs before approvals and applies even with auto-approve on, so a hook that resolves every tool path and rejects paths outside the workspace is the one deterministic boundary check for file tools.
   - Untrusted workspaces and folders already disable auto-approval entirely.
   - The strongest boundary is OS-level: run Bob as a dedicated low-privilege account or in a container or VM. Document this as an optional hardening tier.
10. **Newer IDE policies appear in the changelog and not on the policy page.** `EnableSandbox` (IDE 2.4.0), `OtelConfiguration` / `EnableTelemetry` (2.3.0) and `RequiredExtensions` (2.2.0) are examples. The kit must diff against IBM's current sample files each release.

## Proposed Repository Layout

```
README.md                      entry point, quickstart, support matrix summary
AGENTS.md                      how an agent should work in this repo
CONTRIBUTING.md                contributor workflow, conventions, PR checklist
SECURITY.md                    how to report a vulnerability or a bypass
CHANGELOG.md                   release history (Keep a Changelog), tested Bob versions
docs/                          concepts, architecture, per-platform install, customization, troubleshooting, reference
policy/                        canonical hardened values and rationale
hooks/                         DLP hook scripts (sh and PowerShell), patterns, tests
examples/                      stub examples per pattern, with Python and Node variants
fixtures/                      synthetic test payloads and data only
platform/{linux,macos,windows}/ static reference artifacts for non-Ansible tools
shell/                         managed settings fragment, wrapper, trust and lock notes
ansible/                       role bob_hardening, example inventory and playbook, Molecule scenarios
tools/                         verification and CI helper scripts
.github/                       workflows, issue and PR templates, CODEOWNERS, dependency updates
.gitignore .gitattributes .editorconfig .pre-commit-config.yaml and lint configs at the root
```

---

## Sub-Tasks

Each sub-task is independent and reviewable on its own. Later tasks consume the decisions recorded in earlier ones.

### Task 0 — Documentation baseline and behavior verification

**Intent:** Establish what is actually true before writing content. The IBM docs contradict themselves on Shell policy support, and the policy list differs between the live page and the search index.

**Split for orchestration.** Task 0a is documentation research, which agents can do in parallel (items 1 and 2 below, the documented half of item 7 that produces the control-surface inventory, the sources file, and the first draft of the support matrix). Task 0b is live verification on real Bob installs (items 3 to 8), which needs a lab and a person, and is a human gate. Downstream tasks do not wait for 0b. They use documented values marked `unverified`, and a reconciliation pass runs when 0b results arrive.

**Expected Outcomes**
- `docs/reference/sources.md` lists every IBM doc page used, with the retrieval date and Bob IDE and Shell versions.
- `docs/reference/support-matrix.md` records, per policy and per client (IDE, Shell) × OS: documented, observed working, or unverified.
- A reproducible verification procedure (used again by Task 7).

**Todo List**
1. Download IBM's current sample files (`policy.json`, `com.ibm.bob.mobileconfig`, `IBMBobPolicy.admx` and `IBMBobPolicy.adml`) manually. The zip returned HTTP 403 to automated fetch. Record the exact policy names, value types and registry value types. Do not redistribute IBM files unless the license permits it; author equivalent templates instead.
2. Resolve open questions: `DisabledToolGroups` semantics and valid values; whether `ExcludePayloadFromTelemetry` still exists; `EnableSandbox` and `GatewayUrl` handling; the macOS managed-preference file path that Bob reads when no MDM is present (for example `/Library/Managed Preferences/`); Windows value types for booleans and strings.
3. Test whether Bob Shell honors `/etc/bob/policy.json` (Linux), the `HKLM` keys (Windows) and the `com.ibm.bob` managed prefs (macOS). Use a distinctive `EnforcedHooks` marker hook plus `DisabledAutoApprovalGroups`.
4. Capture the actual `tool_name` values for IDE and Shell (log via a temporary `PostToolUse` hook with `.*`). Capture how MCP tools are named in each client.
5. Confirm where the IDE reads its own (VS Code-level) user settings, for example telemetry, extension auto-update, workspace trust and `http.proxy`, and which keys the IDE and Shell actually share in `~/.bob/settings/settings.json`. Decide whether any VS Code-level parameter is needed to harden the IDE. If none is needed, no VS Code settings artifact is shipped. If some are, deliver them as a deployable artifact (Task 2 and Task 5) and document the settings file location per OS.
6. Check whether Shell reads the hook scripts the same way on Windows (`cmd /c` invoking PowerShell, execution policy, quoting).
7. Content-surface checks (feeds Task 11): for `.bobignore`, rules, `AGENTS.md`, modes, skills, custom agents and personas, slash commands, `mcp.json` and plugins, confirm the exact path per OS, IDE versus Shell precedence (the IDE and Shell docs disagree on custom mode precedence), trust behavior, and whether any policy (including `DisabledToolGroups`, `AllowedExtensions`) governs them. Confirm whether custom agents work in Shell or only as personas, whether the `workflow` and `browser` tool groups exist and are policy-controllable, whether a user-added mode can regrant a group that policy disables, whether `alwaysAllow` in an MCP entry bypasses `DisabledAutoApprovalGroups: mcp`, and how `.bobignore` behaves for the global file in practice.
8. Workspace containment checks: find the settings.json key behind "Allow outside workspace tool requests" and whether it can be enforced or only defaulted; confirm `permissionOptions[read].enableOutsideWorkspace=false` is honored by the IDE as well as Shell; test what each file tool, `execute_command` (with and without the sandbox) and sandboxed commands can read or write outside the workspace; test symlink, `..`, `~`, UNC and drive-letter escapes; confirm whether `browser` (shown in Desktop permissions) is a separate group that policy can disable; confirm which hook `cwd` value represents the workspace root in multi-root workspaces.

**Relevant Context**
- https://bob.ibm.com/docs/ide/security/group-policies
- https://bob.ibm.com/docs/ide/configuration/lifecycle-hooks, https://bob.ibm.com/docs/shell/configuration/lifecycle-hooks
- https://bob.ibm.com/docs/shell/configuration/configuring, /approval-settings, /docs/shell/security/trusted-folders, /docs/shell/core-concepts/tools
- IDE and Shell changelogs (policy additions in IDE 2.2.0, 2.3.0, 2.4.0; Shell 2.0.2, 2.2.0)

**Status:** `[ ] pending`

---

### Task 1 — Repository scaffolding, git practices and contributor guidance

**Intent:** Create a well-governed repository skeleton, so humans and AI agents can contribute consistently and safely. This kit is security tooling, so the repo's own hygiene (no secrets, synthetic test data, reviewed changes, traceable releases) is part of its credibility.

**Expected Outcomes**
- Root documents, each short and actionable:
  - [`README.md`](README.md): what the kit is, who it is for, the three control layers, supported platforms and Bob versions, a support-matrix summary, quickstart (Ansible path and non-Ansible path), repo map, and links into `docs/`. It states plainly that the kit is a starting point to be reviewed and tailored, not a certified configuration.
  - `AGENTS.md`: how an agent (including Bob Shell, which reads `AGENTS.md` hierarchically) should work in this repo. Covers: read the plan and relevant docs first; verify every Bob policy, setting and tool name against `docs/reference/sources.md` and never invent one; mark anything unverified; keep hooks fail-closed (exit 2 on every unexpected path); use only synthetic data and placeholder domains; never add real names, identifiers or customer references; do not edit generated or vendored artifacts by hand; run the lint and test commands before finishing; update docs, the support matrix and the changelog with each behavior change; keep commits small; and ask when a requirement is ambiguous.
  - `CONTRIBUTING.md`: setup, branch and commit conventions, how to add a pattern or a policy, how to update after a Bob release (re-run the Task 0 diff), testing and lint commands, review expectations, and the PR checklist.
  - `SECURITY.md`: how to report a vulnerability or a bypass in the kit's controls, and what is in or out of scope.
  - `CHANGELOG.md` (Keep a Changelog format) and a versioning policy (semantic versioning, tagged releases, and a "tested with Bob IDE and Shell versions" line per release).
  - Existing [`LICENSE`](LICENSE) respected, and `CODE_OF_CONDUCT.md` if the project is public.
- Git and repository configuration:
  - Default branch `main`, protected by documented settings: pull requests required, review required, status checks required, no force-push, linear history (squash or rebase merge).
  - Conventional Commits for messages, small atomic commits, and signed commits recommended.
  - `.gitignore` with sane defaults: OS files (`.DS_Store`, `Thumbs.db`), editor and IDE folders, Python and Node artifacts (`__pycache__`, `.venv`, `node_modules`), Ansible (`*.retry`, `.ansible/`, vault password files, local inventories), Molecule and test output, local verification output, logs, and anything named like a secret (`.env*`, `*.pem`, `*.key`). Example files with a safe suffix are explicitly un-ignored.
  - `.gitattributes`: enforce LF for `.sh`, `.yml`, `.json`, `.plist` and `.md`; handle `.ps1`, `.reg` and `.bat` line endings and encoding deliberately (Windows PowerShell 5.1 needs care with non-ASCII, so keep scripts ASCII-only); mark binary types.
  - `.editorconfig` for indentation and line endings.
  - `CODEOWNERS` so changes to `hooks/`, `policy/` and `ansible/` need security-owner review.
  - Issue templates (bug, bypass report, new pattern request, Bob-release compatibility), and a pull request template with a checklist: docs verified against the current Bob docs, tests run, support matrix updated, changelog updated, synthetic data only.
  - Dependency and Actions updates through Dependabot or Renovate, with Actions pinned by version or digest.
- Quality gates:
  - `.pre-commit-config.yaml` mirroring CI.
  - CI workflow running on every PR: yamllint, ansible-lint, shellcheck, PSScriptAnalyzer, JSON and plist validation, markdown lint, link check, secret scan, and the hook test suite on Linux, macOS and Windows runners.
  - The secret scanner is configured to allow-list the synthetic PII fixtures, so a DLP kit does not fail its own scan.
- Repo `.vscode/settings.json` decision recorded (see below), and placeholder READMEs in each directory.

**Todo List**
1. Create the directory layout (updated below) with a short README in each directory stating what belongs there.
2. Write `README.md`, `AGENTS.md`, `CONTRIBUTING.md`, `SECURITY.md` and `CHANGELOG.md`.
3. Add `.gitignore`, `.gitattributes` and `.editorconfig`, and verify with a test that the ignore rules neither hide intended files nor leak examples of secrets.
4. Add lint configs (`.yamllint`, `.ansible-lint`, `.shellcheckrc`, `PSScriptAnalyzerSettings.psd1`, markdown lint) and `.pre-commit-config.yaml`.
5. Add the CI workflow as thin wrappers around scripts in `tools/` (so it ports to another CI host), and the Dependabot or Renovate config.
6. Add `CODEOWNERS`, issue templates and the PR template. Document recommended branch protection settings in `CONTRIBUTING.md` (these are repository settings and cannot be committed).
7. Define the synthetic-data convention: RFC 2606 domains, reserved or invalid identifier ranges, published test card numbers, and a `fixtures/` location with the scanner allow-list.
8. Decide on the repo `.vscode/settings.json`: it is currently an empty `{}`. Remove it (or ignore it) unless the kit needs workspace-level VS Code settings for contributors (for example recommended extensions or formatter settings), in which case commit a minimal file with comments explaining why. Keep this separate from the IDE-hardening settings in Task 0 and Task 2.
9. Make the first commit sequence clean: scaffolding commit, then docs, then CI, using Conventional Commit messages.
10. Move [`bob-hardening-kit-critic-bars.md`](bob-hardening-kit-critic-bars.md) to `docs/review/bars.md`, create `docs/review/ledger.md` and `docs/decisions/`, and write the shared contract file used by parallel builders (see "Build Orchestration and Review Gauntlet").

**Relevant Context**
- Current repo contains only [`LICENSE`](LICENSE) and an untracked [`.vscode/settings.json`](.vscode/settings.json), which is `{}`.
- Bob Shell loads `AGENTS.md` hierarchically (global, project root and parents, subdirectories), per the Shell Configuring page. The file can be reused as agent guidance for Bob itself.
- The hooks page recommends testing by piping sample payloads into the scripts, which the CI hook tests follow.

**Status:** `[ ] pending`

---

### Task 2 — Hardened policy definition and platform artifacts

**Intent:** Provide one reviewed set of hardened policy values with a documented rationale for each, plus ready-to-use native artifacts per OS.

**Expected Outcomes**
- `policy/` contains the canonical hardened values and a table that gives, for each policy, its purpose, default, rationale, customization guidance and whether it is verified for IDE and Shell.
- `platform/linux/policy.json`, `platform/macos/` (managed-preferences plist and a `.mobileconfig` template with placeholder UUIDs), `platform/windows/` (registry import file and PowerShell setter; guidance for the ADMX/ADML central store).
- A check that static artifacts and the Ansible-rendered output stay identical (golden-file test).

**Todo List**
1. Define hardened defaults and rationale for each policy. Proposed starting points, to be confirmed in review:
   - `DisabledAutoApprovalGroups`: every group except `read` and `todo`, as a default. `read` stays auto-approvable, but only inside the workspace. That scoping is enforced through managed settings (`enableOutsideWorkspace: false`, Tasks 4 and 8) plus the workspace-boundary hook, not through the policy. Include guidance on tightening `read` (add it to the list) and relaxing `subtask`.
   - `DisabledToolGroups`: semantics from Task 0; `mcp` disabled by default with a documented path to allow vetted MCP servers.
   - `EnforcedHooks`: the DLP hook configuration from Task 3, with hook script paths in admin-owned locations.
   - `UpdateMode`: a controlled value (`manual` or `none`) tied to the org's patch process.
   - `EnableSandbox`: on by default (IDE and Desktop command sandbox), once Task 0 confirms the name and type. Document that the allowed-domains list starts empty, so tools that need the network fail until hosts are allowed.
   - `GatewayUrl`, `EnableTelemetry`, `OtelConfiguration`, `AllowedExtensions`, `RequiredExtensions`, `ExtensionsAutoUpdate`: included only where Task 0 verified the name and type. Environment-specific values are placeholders.
2. Produce the Linux JSON, macOS plist and profile, and Windows registry artifacts from the same values.
3. Document value formats: `EnforcedHooks` is a JSON-encoded string with no outer `hooks` wrapper, minified when stored in plist or registry.
4. Document validation: JSON validity (silent ignore on invalid), file ownership and mode, HKLM-over-HKCU precedence, and the HKCU gap.

**Relevant Context**
- Policy page: sources `/etc/bob/policy.json`, `HKLM`/`HKCU` `Software\Policies\IBM\Bob`, managed prefs `com.ibm.bob`.
- Sample file names: `com.ibm.bob.mobileconfig`, `IBMBobPolicy.admx`, `en-US/IBMBobPolicy.adml`, `policy.json`.

**Status:** `[ ] pending`

---

### Task 3 — DLP hook scripts (`UserPromptSubmit` and `PreToolUse`)

**Intent:** Implement deterministic pre-flight blocking of sensitive data, designed for how hooks actually behave (fail-open unless exit 2, run as the user, text-matching only).

**Expected Outcomes**
- POSIX `sh`/`grep`/`awk` scripts for macOS and Linux and PowerShell scripts for Windows, with identical behavior.
- One shared pattern file format with categories: PII (SSN-like, email, phone, national identifiers, card numbers with Luhn check), credentials and keys, production endpoint patterns (hostnames, ports, connection strings), and custom state-owned or regulated data identifiers (placeholders only).
- Fail-closed behavior: every unexpected path exits `2`.
- A test suite that pipes sample payloads in and asserts exit codes (IBM's documented method).

**Todo List**
1. Define the hook set:
   - `UserPromptSubmit`: scan `prompt`.
   - `PreToolUse` on `execute_command`: scan the command text against denied-command and production-endpoint patterns.
   - `PreToolUse` on file-read tools (`read_file`, `office_read`, `grep`, `glob`, `list_files`): check the path against protected path patterns, and scan the target file's content with a size cap.
   - `PreToolUse` on file-write tools (`write_file`, `apply_diff`, `insert_content`, `search_and_replace`, `office_edit`): protected paths and content.
   - `PreToolUse` on MCP tools (`mcp__*`): block or scan payload. Also web or browser-group tools.
   - Optional `PostToolUse` audit logging, and optionally an `http` handler for central audit.
2. Choose matchers as anchored regexes (`^execute_command$` and similar), using the tool names confirmed in Task 0.
3. Set per-hook timeouts below the default 10 s, and design the scripts to be fast with bounded file scanning, since a timeout lets the action proceed.
4. Windows: the command runs through `cmd /c`, so invoke PowerShell explicitly with `-NoProfile`. Document execution-policy handling. Set explicit ACLs on `C:\ProgramData\Bob\hooks` (inheritance disabled, users read and execute only), because default ProgramData ACLs allow users to add files.
5. Linux and macOS: scripts under `/etc/bob/hooks/` (root-owned, mode 755), pattern file root-owned and read-only for users.
6. Write the blocking message so the model and user get a safe, non-leaking reason (never echo the matched sensitive value). The message names the category and gives the next step (how to request an exception).
   - Make each policy hook command a fail-closed launcher: it checks that the script and pattern file exist and are intact, runs the scanner, and exits `2` on any failure. This compensates for Bob's documented behavior that a missing script lets the action proceed.
7. Write tests with fixture payloads for both positive and negative cases, a scripted test for each OS, and a "fail-closed" test (malformed input, missing pattern file).
8. Document limitations: no prompt rewriting; no scanning of command or MCP output; aliases, scripts and encoding can evade command matching; subagents use the same hooks.
9. Include the workspace-boundary hook from Task 8 in the `EnforcedHooks` set.
10. Include the Bob-config write-protection rule from Task 11 (block model-driven writes to `~/.bob/**`, `.bob/**` and `AGENTS.md`) in the pattern file and the `EnforcedHooks` set.

**Relevant Context**
- IDE lifecycle hooks page: "Enforcing security requirements with hooks", the hardening checklist, deny-commands, protect-paths and secrets examples.
- Hook stdin payloads: `prompt` for `UserPromptSubmit`; `tool_name`, `tool_input` for `PreToolUse`. Shell and IDE use the same schema.
- Note on tooling: IBM says only `sh`, `grep` and `cat` are guaranteed; `awk` is an assumed POSIX tool, so confirm availability in Task 0 and fall back gracefully (fail closed).

**Status:** `[ ] pending`

---

### Task 4 — Bob Shell hardening layer

**Intent:** Harden Bob Shell on its own terms, since policy support for Shell is unverified and its config files are user-owned.

**Expected Outcomes**
- A managed settings fragment for `~/.bob/settings/settings.json` containing hardened `approval` (`allowed_permissions` limited to `read` and `todo`, `permissionOptions` with `read.enableOutsideWorkspace: false`, `deniedCommands` list), `session.mcp: false`, `session.subagents` and `session.maxTurns` choices, `security.folderTrust.enabled: true`, telemetry settings, and the global `hooks` block (pointing at the same admin-owned scripts as the policy).
- `~/.bob/trustedFolders.json` guidance (`TRUST_PARENT` for approved roots, `DONT_TRUST` for third-party repos).
- An optional hardened launch wrapper using `--sandbox`, `--command-security` and `--disable-mcp`, with its bypass limits documented (the real binary can still be run directly).
- Documentation of the optional OS lock for `settings.json` (`chattr +i`, `chflags schg`/`uflags`, Windows deny ACL), off by default, with trade-offs: it blocks `/settings` and UI changes, and may affect Bob writes.
- Notes on `BOB_GATEWAY_URL`, `BOB_API_KEY` precedence and sandbox flags for CI `bob run`.

**Todo List**
1. Define the settings fragment and the merge rule: managed keys override, unmanaged user keys are preserved.
2. Define how global hooks in the fragment relate to `EnforcedHooks`: if Shell honors policy, the fragment's hooks are redundant but harmless; if not, they are the only layer and are user-editable (drift-remediated, not prevented).
3. Verify which Shell keys exist for external URL fetch control (the changelog mentions a setting but the docs I read do not name it), and add it if confirmed.
4. Write the wrapper for macOS, Linux and Windows; document that it is a convenience, not an enforcement point.
5. Document the lock mechanism per OS with removal and rollback steps.

**Relevant Context**
- Shell docs: Configuring, Approval settings, Lifecycle hooks, Trusted folders, Tools (tool groups), non-interactive options, changelog (2.1.0 `--command-security`, 2.2.0 `--sandbox`).
- Shell 2.0.1 fix: writes to `~/.bob/*/settings.json` always require explicit approval, even with auto-approve on.

**Status:** `[ ] pending`

---

### Task 5 — Ansible role and drift remediation

**Intent:** Deploy and continuously enforce all of the above with a single role that runs with root/SYSTEM privileges, while staying portable to other tools.

**Expected Outcomes**
- `ansible/roles/bob_hardening` with per-OS task files, defaults (hardened), templates, and handlers. A sample inventory and playbook.
- Idempotent deployment of:
  - the policy source (`/etc/bob/policy.json`; `HKLM` registry values via `ansible.windows`; macOS managed preferences, with MDM documented as the supported route);
  - hook scripts and the pattern file with correct ownership and ACLs;
  - the managed user settings fragment, merged per user.
- Drift remediation that reports changes clearly and corrects them: scheduled runs through AWX/AAP schedules, `ansible-pull`, cron/systemd timers, launchd or a Windows scheduled task. Check mode and `--diff` documented as drift audits.
- A role variable set for per-environment customization (patterns, protected paths, groups, optional policies, managed users list) and a documented override hierarchy.

**Todo List**
1. Design variables: hardened defaults in `defaults/main.yml`, with the rationale linked to `policy/`.
2. Linux tasks: create `/etc/bob/`, deploy `policy.json` (validated JSON, root:root 644), deploy hooks (root:root 755), manage per-user settings fragment.
3. macOS tasks: document and implement the managed-preferences approach as verified in Task 0, with a clear note on when an MDM configuration profile is the correct production route.
4. Windows tasks: HKLM policy values, hook directory ACLs, per-user settings fragment, with the connection method documented (WinRM or SSH).
5. Per-user enumeration strategy for settings and trust files (explicit list or discovery), and handling of users without a home yet.
6. Settings merge using Ansible-native JSON handling (no jq dependency on endpoints).
7. Drift flow: verify, correct, report; define what counts as drift (policy, hooks, scripts, settings fragment, lock state).
8. Add an uninstall or rollback variable.
9. Add Molecule (or equivalent) tests for Linux and syntax and lint tests for macOS and Windows tasks. State clearly what cannot be automatically tested.
10. Write the "equivalent in other tools" mapping: Intune, Jamf and other MDM; domain GPO with ADMX; Puppet, Chef, Salt.

**Relevant Context**
- IBM policy page tip: Ansible, Chef, Puppet and Salt are supported for deploying `/etc/bob/policy.json`.
- Policies are read at startup, so changes apply the next time Bob starts. Document this for rollout.

**Status:** `[ ] pending`

---

### Task 6 — Verification and audit tooling

**Intent:** Give operators a way to prove the controls are active and enforced on a real endpoint.

**Expected Outcomes**
- `tools/verify` scripts per OS that report effective state: policy source present and valid, ownership and ACLs, hook script hashes, settings fragment drift, lock state.
- A manual smoke-test checklist for IDE and Shell: prompt containing a test PII value is blocked, a read of a protected file is blocked, an `execute_command` to a production-style endpoint is blocked, auto-approval toggles are locked, user edits to policy sources fail or are reverted.
- Results format that feeds the support matrix from Task 0.

**Todo List**
1. Write the verify scripts, read-only, no dependencies beyond the Task 3 toolset.
2. Write the smoke-test checklist with expected messages and exit behavior.
3. Add a "tamper test" procedure: standard user attempts to edit policy, hook scripts and settings; document expected outcomes per layer (prevented versus detected on next Ansible run).

**Status:** `[ ] pending`

---

### Task 7 — Documentation set

**Intent:** Make the kit understandable to security teams who are new to Bob: how settings work, how they are applied, and how they are enforced.

**Expected Outcomes**
- `docs/concepts.md`: the three layers, precedence, and where each setting lives.
- `docs/how-it-works.md`: how policies, `settings.json` and hooks are read and applied (startup read, locked toggles, merge order, trust behavior), and what enforces each layer.
- `docs/threat-model-and-limits.md`: what the kit prevents, what it only detects, and what it cannot cover.
- `docs/install/` per platform, with Ansible and non-Ansible paths.
- `docs/customize.md`: scenarios including blocking PII from inference payloads, production database endpoints, regulated or state-owned identifiers, vetted MCP allowlists, self-hosted gateway, proxies, CI `bob run`, team-specific exceptions.
- `docs/troubleshooting.md`: silent-ignore cases, HKCU gap, quoting on Windows, timeouts, upgrade checks.
- `docs/maintaining.md`: re-run the Task 0 diff after each Bob release.

**Todo List**
1. Write each document using only verified facts, marking unverified items.
2. Include diagrams in docs where they help (rendered in the chat, not in this plan file).
3. Cross-link each hardened default to its rationale and customization guidance.
4. Review wording to keep it vendor-neutral on the management tool: Ansible is the reference implementation, with the equivalents table.

**Status:** `[ ] pending`

---

### Task 8 — Workspace containment (keep Bob inside the current workspace)

**Intent:** Restrict Bob to the current workspace as far as the platform allows. `read` auto-approval applies only to paths inside the workspace, and anything outside is blocked or needs explicit approval. Each layer's strength and gaps are documented honestly, because no single documented control is a hard boundary.

**Expected Outcomes**
- Managed settings: `approval.permissionOptions` with `read.enableOutsideWorkspace: false`, plus the IDE's "Allow outside workspace tool requests" setting turned off (key confirmed in Task 0). Both are deployed and drift-reverted by Ansible.
- A workspace-boundary `PreToolUse` hook (sh and PowerShell, same shared config) that resolves every path argument of the file tools and rejects any path that resolves outside the workspace root or an explicit allowlist of extra roots. It must handle relative paths, `..`, `~`, symlinks, Windows drive letters and UNC paths, and fail closed when the path cannot be resolved.
- A best-effort `execute_command` check that rejects commands naming absolute paths, `~`, or `..` that escape the workspace, with the limits of text matching documented.
- Command sandbox enabled by default: `EnableSandbox` policy for IDE and Desktop, and `--sandbox` or `--command-security` in the Shell wrapper. The network allowlist starts empty, and write and read scope is documented from Task 0 tests.
- MCP disabled by default (Task 2 and Task 4), because MCP servers run outside Bob's file-tool boundary.
- Workspace trust: documentation and defaults that keep untrusted folders in safe mode (Shell `security.folderTrust.enabled: true`, `TRUST_PARENT` only for approved workspace roots), plus a global `~/.bob/.bobignore` with deny patterns for credentials and secrets.
- A documented optional OS-level tier (dedicated low-privilege account, container or VM, filesystem ACLs) for teams that need a hard boundary.
- A containment test matrix: attempts to read, list, search, write and execute outside the workspace, via each tool and via symlink and `..`, with the expected result per layer.

**Todo List**
1. Use Task 0 results to confirm the setting keys and what each layer actually blocks.
2. Define the boundary configuration: workspace root source (hook `cwd` or git root), the additional-allowed-roots variable, and a protected-path list that is denied even inside the workspace (for example `.env*`, key files).
3. Implement the boundary hook for POSIX sh and PowerShell, with path canonicalization that does not require tools beyond the Task 3 toolset (fall back to fail closed).
4. Implement the `execute_command` heuristic and document its bypasses (scripts, aliases, encoded paths).
5. Add the managed settings and policy values to the Task 2 and Task 4 artifacts and to the Ansible variables.
6. Document the multi-root workspace and shared-folder case, including how to add approved extra roots.
7. Write the containment test matrix and add it to Task 6's smoke tests.

**Relevant Context**
- Shell approval settings: `permissionOptions[{groupId: read, enableOutsideWorkspace}]`.
- Desktop and IDE: Workspace sandbox page (sandbox scope, `EnableSandbox`, empty allowed-domains list, "Allow outside workspace tool requests"), Permissions and approvals, Workspace trust.
- `.bobignore` page: applies only within the workspace and does not restrict arbitrary shell commands.
- Shell changelog 2.0.6 (outside-workspace calls in non-interactive runs need both the global setting and the group permission) and 2.2.0 (`--sandbox`).

**Status:** `[ ] pending`

---

### Task 9 — Stub examples and alternative-runtime examples

**Intent:** Give security teams copy-and-adapt starting points for the common patterns, so they can customize the kit without reverse-engineering the production scripts. Native `sh` and PowerShell remain the supported default, and a few Python and Node examples show how to go further when a runtime is available.

**Expected Outcomes**
- `examples/` with one directory per pattern. Each has a short README (purpose, hook event, inputs, exit codes, how to test, and a status of `stub` or `tested`), a sample payload fixture, and a test command.
- Pattern stubs covering at least:
  - block a prompt (`UserPromptSubmit`);
  - deny commands and production endpoints (`PreToolUse` on `execute_command`);
  - protect paths and scan file content before reads and writes;
  - workspace boundary (from Task 8);
  - gate or allowlist MCP tools (`mcp__*`);
  - inject context (`SessionStart`) and the `updatedInput` rewrite form of `PreToolUse`;
  - audit logging to a file, and to a central collector with an `http` handler;
  - PII categories (SSN-like, card numbers with Luhn, email, phone, national identifiers) and a regulated-identifier template;
  - the IDE-only permission events (`PermissionRequest`, `PermissionResolved`), if Task 0 confirms them;
  - settings fragments (per-team override, per-project `.bob/settings.json`, trusted folders);
  - policy variations (vetted MCP allowlist, self-hosted gateway, proxy, OpenTelemetry);
  - Ansible `group_vars` overrides (per team, per OS) and a stub mapping to other tools (Intune, Jamf, GPO, Puppet, Chef, Salt).
- A few Python and Node.js hook examples (for example prompt PII scan, a structured allowlist check, JSON-aware path boundary check). Each includes a fail-closed wrapper that exits `2` if the runtime is missing, crashes or times out, plus a note that the runtime is not guaranteed on endpoints and must be shipped or pinned by the deployment (IBM's guidance).
- A shared fixture set of synthetic data only (invalid or reserved ranges, RFC 2606 domains, published test card numbers), allow-listed in the secret scanner.

**Todo List**
1. Define the example directory template and README template, and mark every example as `stub` until a test passes.
2. Write the native examples first (from the Task 3 and Task 8 scripts) so they stay in sync, then the Python and Node variants.
3. Add example tests to the CI matrix (Linux, macOS, Windows runners where the runtime exists), skipping Python and Node examples cleanly when the runtime is absent.
4. Cross-link each example from `docs/customize.md` (Task 7).

**Relevant Context**
- IDE and Shell lifecycle hooks pages (payload schemas, exit-code rules, `updatedInput`, `http` handlers, hardening checklist).
- IDE changelog 2.3.0 and 2.4.0 for the extra hook events, to be confirmed in Task 0.

**Status:** `[ ] pending`

---

### Task 10 — Bar harnesses: scenario suites, replay corpus and drift injection

**Intent:** Turn as much of the three bars as possible into runnable checks, so critics compare against measured results and not opinions.

**Expected Outcomes**
- `fixtures/benign-corpus/` and `fixtures/malicious-corpus/`: synthetic payloads (prompts and tool inputs) for the Developer and CSO bars, including lookalikes that must not be blocked. Everything is synthetic and allow-listed in the secret scan.
- `tools/replay`: replays the corpora through the hook scripts on each OS and reports block decisions, false-positive rate, and p50 and p95 latency.
- A Molecule scenario (Linux) that injects the Automation Architect drift faults and asserts the outcome, plus an idempotency check (second run `changed=0`).
- A scripted tamper test for the CSO scenarios 8 and 9 (standard user edits, missing script, crash, timeout).
- A scorecard output format (`docs/review/scorecards/`) that records pass or fail per scenario, with the Bob and kit versions.

**Todo List**
1. Define the corpus format and a first set of cases per category (PII, credentials, production endpoints, protected paths, boundary escapes, benign lookalikes).
2. Write the replay harness (native `sh` and PowerShell, with the same report format).
3. Write the drift-injection and idempotency checks around the Task 5 role.
4. Write the tamper test and add the scorecard writer.
5. Wire the harnesses into CI where the platform allows, and document the manual (lab) scenarios.

**Relevant Context**
- Bars file: scenario tables and measurable halves for each critic.
- Depends on the Task 3 hook scripts (replay) and the Task 5 role (drift injection). Authored early as a skeleton so builders see the target.

**Status:** `[ ] pending`

---

### Task 11 — Content and extension surface governance

**Intent:** Cover every Bob surface that shapes what Bob reads, is told, can do and can connect to, beyond policies, `settings.json` and hooks. Most of these live in user-writable `~/.bob/` locations or arrive with a cloned repository, so the kit must say for each one whether it is enforcement or advice, who can change it, and how the kit manages it. The inventory is in design principle 11.

**Expected Outcomes**
- `content/` holds admin-managed templates, deployable by Ansible or any other tool, with a static copy per OS path:
  - Global `~/.bob/.bobignore` (gitignore syntax) denying credentials, keys, `.env*`, cloud and SSH config, browser profiles, and organization-specific data paths. Documented limits: it covers Bob's file tools and a fixed list of file-reading commands, not arbitrary `execute_command`, and global patterns containing `/` or `~/` are not enforced for `execute_command`.
  - Global rules in `~/.bob/rules/` (security conduct: do not exfiltrate, do not widen scope, report blocked actions rather than work around them). Labeled advisory. Documented that workspace rules and `AGENTS.md` can override global rules and are not read in untrusted folders.
  - Global modes in `~/.bob/settings/custom_modes.yaml` that restrict `edit` with `fileRegex`, drop `execute` and `mcp` where appropriate, and use `allowedSubagents` (IDE). Documented that a user can add a mode that regrants tools, and that mode groups restrict a mode's tools but do not override policy or hooks.
  - Global skills, agents (IDE and Desktop only) and personas (Shell), and slash commands: default is an empty managed directory plus an approval process for vetted entries, each reviewed like code (skills can bundle scripts).
  - Global `~/.bob/settings/mcp.json`: empty by default, no `alwaysAllow` entries, `disabled: true` on anything not vetted, and a vetted-server template with pinned versions and no secrets in the file.
- Plugin and marketplace controls: `AllowedExtensions` and `RequiredExtensions` policy values (Task 2) for IDE extensions, and documentation of what plugins can bundle (hooks, MCP, skills, modes, rules under `~/.bob/plugins/<name>/`) and how to restrict or review them.
- An untrusted-content guide for cloned repositories: `.bob/` content (settings, hooks, modes, skills, agents, commands, `mcp.json`, rules) and `AGENTS.md` can come from a third party, so they are a prompt-injection and configuration-injection surface. The guide covers trust defaults for IDE and Shell (untrusted folders get safe mode), `DONT_TRUST` and `TRUST_PARENT` handling, a pre-open review checklist, and an optional CI check that flags repositories shipping `.bob/` content.
- A `PreToolUse` hook rule (shared pattern file) that blocks writes to Bob's own configuration surfaces by default (`~/.bob/**`, `.bob/**`, `AGENTS.md`), because a model-driven edit of its own rules, modes, skills or MCP config is a privilege-widening path. The IDE and Shell already require explicit approval for `~/.bob/*/settings.json`, and the hook extends the idea to the other surfaces.
- A precedence table (IDE and Shell) for each surface: global versus project, which wins, and what trust does to it. Where IDE and Shell docs disagree (for example custom mode precedence), record the verified behavior from Task 0.
- Drift management for the user-writable files: the Ansible role (Task 5) owns them, reverts drift, and reports changes. Where users are allowed to add their own content, the role manages a marked region or a separate managed file and leaves unmanaged entries alone, with the choice documented.

**Todo List**
1. Use the Task 0 results to fix, per surface, the exact path per OS, precedence, trust behavior and whether any policy governs it. Do not assume a surface is lockable.
2. Author the `content/` templates and a README per template that states its enforcement class (hard, hard with limits, advisory), its bypasses and how to customize it.
3. Add the config-surface write-protection rule to the Task 3 pattern file and tests, and include it in `EnforcedHooks`.
4. Add the vetted-extension, vetted-MCP and vetted-skill approval workflow (request, review checklist, add to the managed set, record in `docs/decisions/`).
5. Write the untrusted-repository guide and the optional CI repo-scan script under `tools/`.
6. Add the Ansible variables and per-OS destination paths for the managed content (hand off to Task 5), and the verify checks (hand off to Task 6).
7. Add scenarios to the bars (see the bars file) and fixtures for them in Task 10: a cloned repo with a malicious `.bob/custom_modes.yaml`, `.bob/mcp.json`, skill and `AGENTS.md`; a user-added global mode that regrants `execute`; a user edit of global `.bobignore`; and a model-driven edit of a rules file.

**Relevant Context**
- IDE docs: `.bobignore`, Rules, Custom modes, Skills, Custom agents, Slash commands, MCP, Marketplace, Workspace trust. Shell docs: Custom modes, Custom rules, Agent personas, MCP, Trusted folders.
- IDE 2.3.0 plugins and 2.4.0 MCP-supplied skills (changelog).
- Settings `bob-code.useAgentRules` (IDE) and `bob-shell.useAgentRules` (Shell) disable `AGENTS.md` loading. Decision: the kit sets both to `false` by default (see Decisions) and documents how and why a team may turn it back on.

**Status:** `[ ] pending`

---


## Build Orchestration and Review Gauntlet

**Method.** The lead agent (Agent mode) orchestrates. It fans out subagents in parallel whenever tasks do not depend on one another, and runs a gauntlet loop on every task: a builder, then three separate critics, repeated until all three prefer our work over their bar.

**Subagent constraints to design around**
- Subagents cannot spawn subagents, so the structure stays two levels deep: the lead runs the builders and the critics.
- Several `spawn_subagent` calls in one turn run in parallel. Anything that depends on another task's output waits for the next wave.
- Builders and critics each start with fresh context (no fork of the parent conversation). A builder gets the plan file, its task section, the contract (below) and the bars file. A critic gets only the deliverable paths, its bar, and its persona. It never sees the builder's reasoning or effort.
- Parallel builders must not collide: each task declares the paths it owns, works on its own branch (`task/<n>-<slug>`, ideally in a separate git worktree), and the lead merges after the gauntlet passes, using Conventional Commit messages.

**Shared contract (authored first, before any fan-out).** One short file that every builder reads, so parallel work lines up: canonical variable names and policy keys, the hook payload fields and exit-code rules, the tool-name table, directory ownership per task, the synthetic-data convention, the decision log (`docs/decisions/`), and the evidence-level vocabulary (`documented`, `observed`, `unverified`).

**Dependency waves**

| Wave | Tasks that can run in parallel | Gate to enter |
|---|---|---|
| 0 | Contract and bar files; Task 0a (docs research and sources); Task 1 (scaffolding) | None |
| 1 | Task 2 (policy artifacts); Task 3 (hook scripts); Task 10 skeleton (corpora and harness) | Wave 0 done; Task 0a values (unverified items marked) |
| 2 | Task 4 (Shell layer); Task 8 (workspace containment); Task 11 (content and extension surfaces) | Task 3 hook contract; Task 0a surface inventory |
| 3 | Task 5 (Ansible role); Task 9 (examples); Task 10 (harnesses completed) | Tasks 2, 3, 4, 8 and 11 merged |
| 4 | Task 6 (verify tooling); Task 7 (docs final pass, drafted incrementally earlier) | Task 5 merged |
| 5 | Whole-kit integration gauntlet | All tasks merged and Task 0b results reconciled |

**Human gate (Task 0b).** Live verification on real Bob installs needs a lab and a person. It does not block the waves: downstream tasks proceed on documented values marked `unverified`. When the live results arrive, a reconciliation pass updates the support matrix and re-runs the affected critics.

**Platform order and lab.** Build and verify on macOS first, using the local Bob IDE and Shell. Then confirm on Linux over SSH (Bob Shell, with `/etc/bob/policy.json` and the Molecule tests) and, if available, on a Linux desktop with Bob IDE. Windows is documented and linted but not run live until the client test stage, so the Windows hook scripts, ACLs, registry values and Ansible tasks are written from the docs, reviewed with extra care (quoting through `cmd /c`, execution policy, ASCII-only scripts, HKLM versus HKCU), and every Windows row in the support matrix and critic scorecards says `documented` or `unverified`. Critics treat unverified Windows content as a documented gap, not a failure, and the Windows lab checklist (Task 0 items 3 to 8, Task 6 smoke tests) is written so it can be run later without further design. macOS is the reference: a control is "done" when it works there, then each other platform is a port plus a confirmation.

**The gauntlet loop, per task**
1. Builder implements the task on its branch and runs the checks it can.
2. Three critics run in parallel with fresh context: CSO, Automation Architect, Developer. Each runs the scenarios in its bar against the real output, compares ours with its reference answer blind, and returns a binary verdict (ours or the bar), the single biggest remaining gap, and a must-fix list. A critic that has no stake in the change returns `N/A` (counts as a pass).
3. The builder fixes the gaps and the critics run again with new fresh context.
4. Exit when all three prefer ours. There is no round limit. If the same gap comes back unchanged in two consecutive rounds, or two critics conflict on a protective control, the lead stops and asks the human, and logs the decision in `docs/decisions/`.
5. The lead merges the branch, updates this plan's status, and records the round results in the ledger.

**Progress ledger.** `docs/review/ledger.md`, updated by the lead after every round: task, round, each critic's verdict, the biggest gap, and the fix. Scorecards from Task 10 sit beside it.

**Final integration gauntlet.** After all waves, the three critics review the whole kit against their bars end to end, including the lab results, before any release tag.

**Paste-ready orchestration prompt** (portable form, no Claude Code-only commands):

```
Build the Bob hardening kit described in bob-hardening-kit-plan.md, one task at a time, running independent tasks in parallel on separate git branches whenever their dependencies allow.

The bars are the three authored in bob-hardening-kit-critic-bars.md: the CSO sensitive-use assurance bar, the Automation Architect fleet-enforcement bar, and the Developer still-useful bar. Read them first and compare against their scenario suites and reference answers directly, not against a summary of them.

For each task, fan out a builder and three separate critics, one per bar, each with fresh context. A critic runs the real scenarios against the actual output, puts ours next to its bar's reference blind with the labels stripped, says which is better, and names the single biggest remaining gap. Then it goes back to the builder.

The critics should be harsh. Praise is not useful. If ours does not win all three, it keeps going. A gap that comes back unchanged twice, or a conflict between critics on a protective control, goes to me instead of looping.

Keep looping on each task until all three critics pick ours blind. Do not stop before that. Run the builders and critics as parallel subagents.

Keep a live progress ledger in docs/review/ledger.md so I can watch it.
```

---

## Suggested Order

Follow the dependency waves above. In short: 0a and 1 → 2, 3 and the Task 10 skeleton → 4, 8 and 11 → 5, 9 and Task 10 completion → 6 and 7 → integration gauntlet. Task 0b (lab verification) runs alongside and is reconciled when its results arrive. Documentation (Task 7) is drafted incrementally alongside each task.

## Decisions Confirmed in Review

- Hook runtime: dependency-free `sh`/`grep`/`awk` on macOS and Linux, PowerShell on Windows, one shared pattern file.
- Shell locking: layered, with the optional OS lock off by default.
- `DisabledAutoApprovalGroups` default: every group except `read` and `todo`.
- `read` auto-approval is limited to the current workspace, and Bob is contained to the workspace as far as the platform allows (Task 8). This is layered because no documented control is a hard boundary on its own.
- IBM sample files: not vendored by default. Author equivalent templates and document how to diff against IBM's current files (Task 0 re-checks the license).
- Task 1 is expanded to cover git practices and contributor and agent guidance (see Task 1).
- Repo `.vscode/settings.json` is currently an empty `{}` and untracked. Commit it only if the kit needs workspace-level VS Code settings for contributors. IDE-hardening VS Code settings are a separate matter: if Task 0 finds that any VS Code-level parameters are needed to harden Bob IDE, they ship as a deployable artifact under `platform/` and `ansible/`, not as this repo's own `.vscode/`. If no VS Code defaults need changing, omit both.
- Stub examples for the main patterns are in scope (Task 9), with a few Python and Node examples alongside the native `sh` and PowerShell ones. The native tools remain the default and the supported path.
- All Bob control surfaces are in scope, not only policies, settings and hooks: `.bobignore`, rules and `AGENTS.md`, modes, skills, custom agents and personas, slash commands, MCP configuration, plugins and marketplace, and workspace trust (principle 11 and Task 11). Surfaces that are prompts or user-writable are treated as managed-and-drift-reverted or advisory, and never described as enforcement unless the docs say so.
- CI host: GitHub and GitHub Actions (Linux, macOS and Windows runners run the hook tests on all three). CI stays a thin wrapper around scripts in `tools/` so it ports easily.
- Build method: parallel subagent fan-out by dependency wave, with a gauntlet loop of three critics per task against the authored bars in [`bob-hardening-kit-critic-bars.md`](bob-hardening-kit-critic-bars.md) (see "Build Orchestration and Review Gauntlet").
- The critic bars are authored for this kit (CSO assurance, Automation Architect fleet enforcement, Developer usefulness), not taken from an external framework.
- `AGENTS.md` loading is blocked by default (`bob-code.useAgentRules: false`, `bob-shell.useAgentRules: false`, deployed as managed settings and drift-reverted). It is a documented, user-toggleable control: `docs/control-surfaces.md` explains what enabling it does (project guidance is loaded, and so is any prompt injection a cloned repo carries, in trusted folders), and Task 11 ships a short "enable AGENTS.md" procedure with a per-team variable and an exception path. Trust still limits it: untrusted folders never load it.
- Platform order: macOS first (native for the builder, so every artifact is built and tested there), then Linux, then Windows. Linux live checks use a remote SSH host with Bob Shell, and possibly a desktop with Bob IDE. Windows is not tested live until the client test stage. Until then Windows artifacts are built from the documentation as carefully as possible, lint-checked, reviewed against the docs, and marked `documented` or `unverified` in the support matrix, never `observed`.

## Open Items

- Subagent types available in Agent mode (the Plan-mode tool only offers a read-only `explore` type): critics need to run tests and scripts, so confirm a type with command execution is available when the build starts.
- Lab details still to collect: the SSH host details for the Linux Bob Shell machine, and whether the Linux desktop with Bob IDE is available (see "Platform order and lab" above).
