# Developer Guide: Working with Hardened IBM Bob

This one-page guide explains what changes when your workstation is hardened with the IBM Bob Enterprise Hardening Kit, why each control is in place, and how to maintain high productivity.

---

## 1. Summary: What Changes for You

| Capability | Unhardened Default | Hardened Enterprise Baseline | Why This Exists |
|---|---|---|---|
| **File Reading & Search** | Interactive or auto-approved everywhere | **Auto-approved inside project workspace** | You can search, grep, read, and index files with zero friction inside your project root. Out-of-workspace reads prompt for confirmation. |
| **File Edits & Code Generation** | Toggleable auto-approval | **Requires explicit approval per change** | Prevents unintended file overwrites, deletions, or unreviewed AI-generated code edits. |
| **Command Execution** | Toggleable auto-approval | **Requires explicit approval** (except safe read-only git queries) | Protects your terminal, environment variables, credentials, and system binaries from unreviewed command runs. |
| **MCP Tools** | Connects to any local server | **Manual approval for tool invocations** | Prevents arbitrary third-party Stdio processes from running unchecked. |
| **DLP Guardrails** | No prompt scanning | **Active prompt & tool content scanning** | Blocks accidental paste or transmission of private keys, payment card numbers, or sensitive credentials. |
| **Repository Rules (`AGENTS.md`)** | Auto-loaded from all repos | **Disabled by default; opt-in per trusted repo** | Protects you from indirect prompt injection when cloning unfamiliar or open-source repositories. |

---

## 2. In-Workspace Read Ergonomics (Zero Friction)

- **Reading files, symbols, and searching code (`read_file`, `grep`, `glob`, `list_files`)**: Automatically approved within your workspace root.
- **Read-Only Git Commands**: Basic queries like `git status`, `git diff`, and `git log` can be pre-approved via `allowedExecutors` so Bob explains your branch state without constant confirmation dialogs.
- **Outside Workspace Access**: If Bob needs to read a path outside your project (e.g. `../other-repo` or `/etc/`), it will prompt you for explicit interactive approval.

---

## 3. What to Do When a Request is Blocked

If your prompt or a tool action is blocked by a lifecycle hook:
1. You will see an error message in the chat panel with a category tag (e.g., `[DLP-PROMPT-BLOCK] API Key Detected`).
2. The blocked sensitive token or string will **never** be echoed back into the chat.
3. Review your prompt or target file for embedded credentials, test card numbers, or absolute system paths.
4. Bob is instructed not to retry blocked prompts automatically, avoiding endless retry loops.

---

## 4. Requesting Exceptions & Enabling Team Rules

### Enabling `AGENTS.md` for a Trusted Repository
If your team maintains an approved `AGENTS.md` or `.bob/rules/` in your repository:
1. Confirm the workspace folder is set to **Trusted** in Bob.
2. Submit an exception ticket or pull request to your team's Ansible inventory or MDM group updating `bob_hardening_enable_agent_rules: true`.
3. Standard SLA for inventory exception merges is within 1 business day.
4. *Note:* Changing user settings locally is temporary; scheduled drift remediation will revert unapproved manual edits to preserve baseline security.

### Vetting New MCP Servers or Extensions
To add an enterprise-approved MCP server or IDE extension, request an addition to the managed `mcp.json` or `AllowedExtensions` baseline through your security platform team.
