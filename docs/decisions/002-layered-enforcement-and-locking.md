# ADR 002: Layered Policy Enforcement and Settings Locking

- **Status:** Accepted
- **Evidence Level:** `documented` (`https://bob.ibm.com/docs/ide/security/group-policies`, `https://bob.ibm.com/docs/shell/configuration/approval-settings`, Bob IDE 2.4.0, Bob Shell 2.2.0)

## Context
Bob endpoints have multiple configuration sources: OS-level Group Policies (`/etc/bob/policy.json`, Windows Registry `HKLM\Software\Policies\IBM\Bob`, macOS Managed Preferences `com.ibm.bob`) and user settings (`~/.bob/settings/settings.json`). Standard developers do not have root or administrator privileges to modify OS-level policy files, but own their home directories and user settings.

## Decision
1. Deploy strict enterprise policies to OS-protected locations with root/admin ownership (`0644` / Admin-only write ACLs).
2. Use Ansible (and other endpoint management tools) to continuously manage and drift-revert `~/.bob/settings/settings.json`.
3. Keep OS-level file locking (e.g. `chattr +i` or deny-write ACLs on `settings.json`) documented as an optional hardening tier, but disabled by default to avoid breaking user-permitted preference adjustments.
4. Treat Bob Shell as receiving settings enforcement via managed `settings.json` and CLI wrapper flags, while validating policy-level inheritance during lab verification.

## Consequences
- Enterprise policy keys cannot be overridden or undone by standard users.
- Drift in user settings is detected and remediated on each configuration management run.
