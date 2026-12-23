# IBM Bob Hardening Kit

A version-controlled enterprise starter kit for hardening and governing [IBM Bob](https://bob.ibm.com/) (IDE and Bob Shell) across macOS, Linux, and Windows developer endpoints.

> **Important Notice:** This hardening kit provides a defensible, audited baseline configuration designed for security teams. It is a starting point to be reviewed, tailored, and tested against your organization's specific compliance and threat model—not a certified turnkey solution.

---

## Overview & Control Layers

The kit implements three complementary defense-in-depth control layers:

```
┌─────────────────────────────────────────────────────────────────────────┐
│ Layer 1: Enterprise Group Policies (Root / SYSTEM Enforced)            │
│   • Locked auto-approval (DisabledAutoApprovalGroups)                   │
│   • Enforced DLP hooks (EnforcedHooks)                                  │
│   • Pinned enterprise gateway (GatewayUrl)                              │
│   • Telemetry and payload export restrictions                           │
├─────────────────────────────────────────────────────────────────────────┤
│ Layer 2: Managed User Settings & Workspace Containment                  │
│   • Workspace-scoped read approvals (approval.permissionOptions)        │
│   • AGENTS.md rule loading disabled by default                          │
│   • Folder trust enforcement (security.folderTrust.enabled)             │
│   • Continuous drift remediation via Ansible / MDM                      │
├─────────────────────────────────────────────────────────────────────────┤
│ Layer 3: Lifecycle DLP & Boundary Hooks                                 │
│   • UserPromptSubmit: Scans typed prompts for sensitive data / PII      │
│   • PreToolUse: Workspace path boundary enforcement and content scan    │
│   • Zero-dependency POSIX sh (macOS/Linux) and PowerShell (Windows)     │
└─────────────────────────────────────────────────────────────────────────┘
```

---

## Supported Platforms & Bob Versions

| Client | macOS | Linux | Windows | Validated Bob Versions |
|---|---|---|---|---|
| **IBM Bob IDE** | Supported (Reference) | Supported | Documented / Linted | IDE 2.0.2 – 2.4.0 |
| **IBM Bob Shell** | Supported (Reference) | Supported (SSH Lab) | Documented / Linted | Shell 2.0.1 – 2.2.0 |

*See [`docs/reference/support-matrix.md`](docs/reference/support-matrix.md) for the detailed per-policy capability and evidence matrix.*

---

## Quickstart

### Path A: Ansible Deployment (Reference Fleet Orchestration)

Deploy the hardening configuration to target hosts using the `bob_hardening` Ansible role:

```bash
# Run syntax and lint checks
ansible-lint ansible/

# Apply hardening playbook
ansible-playbook -i ansible/inventory.example.yml ansible/playbook.example.yml --check --diff
ansible-playbook -i ansible/inventory.example.yml ansible/playbook.example.yml
```

### Path B: Native Static Artifacts (Intune, Jamf, GPO, Puppet, Salt)

Every control is exported as a standalone static artifact under `platform/`:
- **macOS (Jamf / MDM)**: Deploy mobileconfig profile `platform/macos/com.ibm.bob.mobileconfig`.
- **Linux (Puppet / Chef / Salt / Ansible)**: Deploy `platform/linux/policy.json` to `/etc/bob/policy.json` (`mode: 0644`, owner: `root:root`).
- **Windows (GPO / Intune)**: Import ADMX template `platform/windows/IBMBobPolicy.admx` and set registry keys under `HKLM\Software\Policies\IBM\Bob`.

---

## Repository Map

```
.
├── README.md                      # Project entry point and quickstart
├── AGENTS.md                      # AI agent operating instructions
├── CONTRIBUTING.md                # Contributor guide and PR checklist
├── SECURITY.md                    # Vulnerability reporting policy
├── CHANGELOG.md                   # Release history (Keep a Changelog)
├── docs/                          # Architecture, guides, and reference specs
│   ├── contract.md                # Shared contract for builders and agents
│   ├── control-surfaces.md        # Governance of rules, modes, skills, MCP
│   ├── reference/                 # Doc sources, support matrix, inventory
│   ├── review/                    # Gauntlet review bars and ledger
│   └── decisions/                 # Architectural Decision Records (ADRs)
├── policy/                        # Canonical policy definitions & templates
├── hooks/                         # DLP & boundary hook scripts and patterns
├── examples/                      # Language stubs (sh, ps1, py, node)
├── fixtures/                      # Synthetic test data only (RFC reserved)
├── platform/                      # Static reference artifacts (linux, macos, windows)
├── shell/                         # Bob Shell configuration & sandbox wrappers
├── ansible/                       # Ansible role `bob_hardening` and Molecule tests
└── tools/                         # Verification, linting, and CI scripts
```

---

## Documentation Index

- [Shared Contract](docs/contract.md)
- [Support Matrix](docs/reference/support-matrix.md)
- [Documentation Sources Baseline](docs/reference/sources.md)
- [Control Surfaces Inventory](docs/reference/control-surfaces.md)
- [Critic Review Bars](docs/review/bars.md)
- [Review Progress Ledger](docs/review/ledger.md)
- [Architectural Decision Records](docs/decisions/README.md)
