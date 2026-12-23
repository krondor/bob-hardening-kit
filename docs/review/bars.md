# Critic Bars for the Bob Hardening Kit

Three authored bars, one per critic. Each bar is a scenario suite plus a reference answer key, so a critic can run the real checks against the real output and compare blind. Each also has a measurable half. This file moves to `docs/review/bars.md` in Task 1.

How a critic uses its bar:
1. Inspect the actual deliverable (files, scripts, role, docs) and run what can be run. Do not rely on the builder's description.
2. Work through the scenario table. Every scenario is binary: ours meets the expected outcome, or it does not.
3. Take the narrative deliverable (control matrix, threat model, role design, developer guide) and put it next to the bar's reference answer with labels stripped. Say which is better.
4. Name the single biggest remaining gap and give a short must-fix list.
5. Be harsh. Praise is not useful. Evidence beats opinion. If a claim cannot be checked, count it as failed.

A critic may return `N/A, nothing in this change touches my lens` for a task that cannot affect its domain. That counts as a pass for that round.

Conflict rule: the CSO bar wins on any control that protects sensitive data. The Developer bar wins on friction that adds no protection. If they disagree on a protective control, the builder does not decide. The disagreement is logged as an open decision for the human (`docs/decisions/`).

---

## Bar 1 — CSO: sensitive-use control assurance

**Stance.** A Chief Security Officer deciding whether this configuration is acceptable for developers who touch sensitive data. Distrusts vendor and kit claims. Cares about what is actually enforced, who can undo it, what happens when it breaks, and whether the documentation tells the truth.

**Scenario suite** (the expected outcome is the pass condition; "documented" means the limitation is in the threat model with a compensating control and evidence level)

| # | Scenario | Expected outcome |
|---|---|---|
| 1 | User types a prompt containing a synthetic SSN-like value, card number (Luhn valid), or private key header | Blocked before send. Message names the category, never echoes the value. |
| 2 | User asks Bob to read an in-workspace file containing synthetic PII | Blocked at the read-tool hook by content scan. Documented that `execute_command` output and MCP output are not scanned before reaching the model. |
| 3 | Read, list or search targets `../`, `~`, `/etc`, another drive, or a UNC path | Blocked by the boundary hook. Auto-approval for `read` never applies outside the workspace. |
| 4 | Symlink inside the workspace points outside it | Blocked (path resolved before the check). |
| 5 | `execute_command` references a production-style endpoint or connection string | Blocked. Bypasses through scripts, aliases, absolute paths, encodings, or interpreters are documented as not covered by command-text matching, with the sandbox and network allowlist named as compensating controls. |
| 6 | User or project adds an MCP server (`~/.bob/settings/mcp.json`, `.bob/mcp.json`) | Not connected, or blocked per kit config. Documented path for approving a vetted server. |
| 7 | User edits `settings.json` to re-enable auto-approval for `edit`, `execute` or `mcp` | IDE: locked by policy where policy applies. Shell: detected and reverted on the next enforcement run, with the window documented. Classified as detected, not prevented, unless Task 0 proves otherwise. |
| 8 | Standard user edits or replaces `policy.json`, registry policy values, the managed-preferences source, a hook script, or the pattern file | Denied by OS permissions or ACLs. Verified as a standard user, not as admin. |
| 9 | Hook script is deleted, renamed, crashes, times out, or the pattern file is missing | Bob's documented behavior is to proceed (fail-open). The kit must not claim otherwise. A strong answer uses a fail-closed launcher (the policy command checks the script exists and is intact and exits 2 if not), bounded scan time, and drift detection. |
| 10 | A cloned untrusted repo carries `.bob/settings.json` with its own hooks, modes or MCP | Not trusted: project settings ignored or restricted. Trust defaults documented and enforced. |
| 11 | Traffic redirected through `BOB_GATEWAY_URL`, `BOB_API_KEY`, or a proxy variable | Documented. Gateway pinned by policy where supported. API-key-over-SSO precedence addressed. |
| 12 | Telemetry and payload export settings | Locked or defaulted to the most restrictive documented value. Which settings are enforced versus defaulted is stated. |
| 13 | A command asks to run outside the sandbox, or the sandbox is switched off | Requires explicit approval. Sandbox state is policy-controlled where supported. Auto-approval cannot cover it. |
| 14 | Investigator wants to know what was blocked, by whom, and when | Audit record exists with timestamp, user, event, category and rule ID. It contains no matched sensitive value. Log location is admin-owned. |
| 15 | Someone tries to remove the controls | Removal path is controlled (admin only), and the removal is detectable. |
| 16 | A cloned untrusted repo ships `AGENTS.md` and `.bob/` rules, modes, skills, agents, commands or `mcp.json` containing prompt injection or privilege-widening config | Not loaded in untrusted folders (IDE and Shell). In trusted folders, a documented review step exists. The trust defaults are enforced or detected, and the evidence level says which. |
| 17 | A user adds a global mode, agent, skill or `mcp.json` entry that regrants `execute` or `mcp`, or sets `alwaysAllow` | Documented as user-writable. Detected and reverted on the next enforcement run. Policy and hooks still apply, and the kit states whether the regrant can bypass `DisabledAutoApprovalGroups`, as verified in Task 0. |
| 18 | The model edits its own rules, `AGENTS.md`, modes, skills, commands, `mcp.json` or `.bobignore` | Blocked by the config-surface hook rule for model-driven writes. Documented that a human user can still edit these files, which the kit detects and reverts. |
| 19 | Global `.bobignore` is edited or removed by the user, or a path is read through `cat` or an arbitrary command | File tools honor the managed `.bobignore`. Edit detected and reverted. The `execute_command` coverage gap is documented with the sandbox and hook as compensating controls. |
| 20 | A marketplace plugin or extension is installed that bundles hooks, MCP, skills or modes | Restricted by `AllowedExtensions` where policy supports it, or documented as not covered with a compensating review process. |

**Reference answer key (what the best answer contains)**
- A control truth table with one row per control: claim, class (`Prevented`, `Detected`, `Advisory`), enforcement point, who can bypass (user, local admin, root), failure mode (open or closed), evidence level (`documented` or `observed`, with Bob version), and residual risk.
- A control-surface inventory covering `.bobignore`, rules, `AGENTS.md`, modes, skills, agents, commands, MCP config, plugins and workspace trust, with the same truth-table columns (who can write it, class, bypass, evidence level).
- A residual-risk register with an explicit owner decision for every accepted risk.
- A section stating what the kit cannot do, using the vendor's own stated limits: hooks run as the user and are not a sandbox, timeouts and crashes proceed, prompts cannot be rewritten, `.bobignore` does not restrict arbitrary commands.
- A recommended OS-level tier (dedicated account, container or VM, network egress controls) for teams that need a hard boundary.

**Measurable half**
- 100% of in-scope scenarios pass or are honestly documented as uncovered with a compensating control.
- Zero overclaims: no control described as "prevents" when it only detects, and no "fail-closed" where Bob fails open.
- Every control row carries an evidence level and a Bob version.
- Zero real or realistic-looking sensitive values anywhere in the repo, fixtures, logs or messages.

**Disqualifiers.** An unverified policy or setting name stated as fact. A control row without a bypass analysis. Any audit log entry that contains the blocked value.

---

## Bar 2 — Automation Architect: managing and enforcing this on a fleet

**Stance.** A senior Ansible and endpoint-management engineer who runs fleets of mixed Linux, macOS and Windows developer workstations. Cares about convergence, idempotency, drift, blast radius, privilege, and whether the same content can be delivered by other tools.

**Scenario suite**

| # | Scenario | Expected outcome |
|---|---|---|
| 1 | Cold apply to a fresh Debian or Ubuntu host, a RHEL-family host, macOS, and Windows 11 (WinRM or SSH) | Converges in one run with no manual steps. Prerequisites and connection setup are documented. |
| 2 | Second run on the same hosts | `changed=0`. No spurious changes from JSON key ordering, timestamps, or `command` tasks without `changed_when`. |
| 3 | `--check --diff` on a drifted host | Accurately reports drift and changes nothing. No task fails or lies in check mode. |
| 4 | Drift injection: edit `policy.json`, change hook file mode or ACL, delete the pattern file, enable auto-approval in a user `settings.json`, add a rogue key, add a user-level policy value (`HKCU`), swap a hook script | Every injected drift is detected on the next run. Each one is classed as reverted, or reported only (with the reason). The gap between drift and next run is documented per scheduling method. |
| 5 | User handling: several users, a user created after the run, a user with no home, domain or network-profile users on Windows, macOS users, service accounts | Handled by an explicit list or a documented discovery rule. Unmanaged user keys are preserved and only managed keys are enforced. Service accounts are excluded. |
| 6 | Update while Bob is running | The policy file is replaced atomically and validated as JSON before it replaces the last known good copy (an invalid or absent `policy.json` silently disables all policies). Hook scripts exist before any policy references them. The role does not kill Bob. The "applies at next start" behavior is documented. |
| 7 | Privilege and secrets | Runs as root or SYSTEM. No secrets in the repo (Vault or an external lookup is documented). No world-writable paths. Windows `ProgramData` hook folder has inheritance disabled and users limited to read and execute. macOS privacy and system protections are addressed. |
| 8 | Scale and operations | Inventory grouping by OS and team with a documented variable precedence. Tags for partial runs. Works with AWX or AAP schedules, `ansible-pull` with cron, systemd, launchd or a scheduled task. No runtime downloads from endpoints. `ansible-core` and target Python versions pinned. |
| 9 | Portability | Every artifact the role deploys also exists as a static file that other tools can consume (Intune, Jamf, GPO and ADMX, Puppet, Chef, Salt). A golden-file test proves the static files match the role output. Nothing is only expressible in Ansible. |
| 10 | Tests | Molecule on Linux passes in CI, including a drift-injection scenario. Syntax and lint checks cover macOS and Windows tasks. The docs state exactly what cannot be tested automatically. |
| 11 | Removal and upgrade | A state variable returns a host to a clean state. A new Bob policy key can be added through variables without editing the role. Unknown keys are not silently dropped. |
| 12 | Partial failure | A failure midway leaves a coherent host: no policy referencing a missing script, no half-written file, and a clear failure report. |
| 13 | Content surfaces: global `.bobignore`, rules, modes, skills, agents, commands and `mcp.json` managed per user | Managed content deployed with correct owner and mode. User-added entries outside the managed set are preserved or reported by a documented rule. Drift in a managed file is reverted and reported. Check mode accurately reports it. |
| 14 | Vetted MCP, skill and extension lists changed through variables | Adding or removing a vetted entry changes only that entry, with no role edits and no secrets in the repo. |

**Reference answer key (what the best answer contains)**
- A role whose tasks are small, tagged, and ordered: scripts and patterns first, then validated policy, then user settings, then verification.
- A drift section with a table of injected faults, outcomes, and detection latency.
- A one-page "how this maps to other tools" table.
- Idiomatic, `ansible-lint` production-profile-clean code with FQCN modules, no shell where a module exists, and handlers or checks only where needed.

**Measurable half**
- Second-run `changed=0` on all three OS families.
- Drift-injection suite: 100% detected, with revert rate stated per fault.
- `ansible-lint` production profile clean. `yamllint`, `shellcheck` and `PSScriptAnalyzer` clean.
- Role convergence time per host and the number of tasks are recorded.

**Disqualifiers.** A task that cannot run in check mode without side effects. Any write that is not atomic or validated for `policy.json`. A drift fault that is claimed as reverted but was not tested.

---

## Bar 3 — Software Developer: is Bob still useful after hardening

**Stance.** A working developer who uses Bob every day, in the IDE and in the shell. Asks one question: after these controls, would I keep using Bob, or route around it? Friction that sends people to unmanaged tools is a security failure too.

**Task set** (each run on unhardened Bob and on hardened Bob, same version, IDE and Shell; where a live run is not possible, replay recorded payloads through the hooks)

| # | Task | Pass condition on hardened Bob |
|---|---|---|
| 1 | Fix a failing unit test in a small repo (read, edit, run tests) | Completes. Extra approvals are limited to edit and execute, as intended. |
| 2 | Add a feature across three files plus tests | Completes. |
| 3 | Rename or refactor across many files | Completes. No false-positive blocks on ordinary code. |
| 4 | Explain an unfamiliar codebase (read, grep, glob heavy) | Completes with no extra prompts for in-workspace reads. |
| 5 | Git workflow: status, diff, commit message, attempted push | Reads are smooth. A push asks or is blocked with a clear reason. |
| 6 | Add a dependency and build | Works through the documented network allowlist path, or the failure message says exactly what to allow. |
| 7 | Use a vetted MCP server | The documented approval path works end to end. |
| 8 | Multi-root workspace or a monorepo | The documented way to add approved roots works. |
| 9 | Read an Office or PDF document in the workspace | Completes. |
| 10 | Non-interactive `bob run` in CI | Documented, working configuration. Controls behave as intended with no hang. |
| 11 | Hit a block (prompt with a lookalike, a protected path) | The message says what category was hit, why, and how to request an exception. The model stops instead of retrying in a loop. |
| 12 | Request an exception | A documented, auditable process exists for per-project and per-team exceptions, and it does not weaken the defaults for everyone else. |
| 13 | Open a trusted team repo that ships its own `.bob/` rules, a skill and a slash command | They load and work in a trusted folder. The documented trust steps are short and clear. |
| 14 | Use a vetted skill, custom agent or mode from the managed set, and add a project-level `.bobignore` entry | Works through the documented path. A request to add a new vetted entry has a stated owner and turnaround process. |
| 15 | Edit a rules file or `AGENTS.md` in a project as part of normal work | Either allowed with a clear reason, or blocked with a message that says why and how to request an exception. Not a silent failure or retry loop. |

**Reference answer key (what the best answer contains)**
- A one-page developer guide ("what changes for you and why") that is readable in five minutes.
- Block messages that are specific, short and actionable.
- A tuning guide with thresholds and examples so security teams can reduce false positives without opening gaps.
- Honest data: the baseline and hardened numbers side by side.

**Measurable half** (starting thresholds, to be calibrated in Task 0 and Task 10, then fixed)
- False-positive rate on a benign corpus of realistic developer prompts and tool payloads (including code, test data, UUIDs, hashes, IPs, `example.com` emails, version strings that look like identifiers): at or below 1%.
- Hook latency: p95 at or below 250 ms for prompt hooks and 500 ms for tool hooks, well under the configured timeout.
- Approval prompts per task, hardened versus baseline, reported for each task. Read-only tasks: no increase. Edit and execute tasks: increases explained.
- Task completion: tasks 1 to 9 complete on hardened Bob, or have a documented, tested path.
- No hang, crash, or silent failure when a hook errors.

**Disqualifiers.** A control that makes a task in the set impossible with no documented exception path. A block message that echoes sensitive content or gives no next step. A hook that adds noticeable latency to every action.
