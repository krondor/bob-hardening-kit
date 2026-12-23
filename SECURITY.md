# Security Policy

## 1. Reporting Vulnerabilities and Control Bypasses

We take the security of the IBM Bob Hardening Kit seriously. If you discover a security vulnerability, control bypass, false-negative in DLP pattern matching, path traversal escape in the lifecycle hooks, or sandbox containment escape:

- **Do NOT open a public GitHub issue.**
- Report your findings privately to the repository security maintainers via GitHub Security Advisories or by emailing `security@example.com`.
- Include a minimal reproducible test case using strictly **synthetic data** (RFC 2606 domains, placeholder tokens).

---

## 2. Scope of Security Coverage

### In Scope
- Bypasses in lifecycle hook scripts (`UserPromptSubmit`, `PreToolUse` DLP and boundary checks).
- Insecure default permissions or world-writable paths in deployment roles and static templates.
- Inconsistencies or misconfigurations in enterprise policy templates (`policy.json`, ADMX, mobileconfig).
- Command execution sandbox configuration escapes or bypasses.
- Secret leaks or unredacted logging in audit trails.

### Out of Scope
- Architectural limitations inherent to IBM Bob itself (e.g. model-level prompt extraction, arbitrary shell execution escapes when the command sandbox is disabled).
- Compromise of root or local administrator accounts (if an attacker has root/admin, they can modify endpoint policy files).
- Network-level egress filtering (intended to be complemented by enterprise firewalls/proxies).
