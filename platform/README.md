# Static Platform Artifacts (`platform/`)

This directory contains pre-rendered, standalone policy artifacts for deployment via non-Ansible device management tooling (Intune, Jamf, GPO, Puppet, Chef, Salt).

## Subdirectories
- `linux/`: `/etc/bob/policy.json` static template.
- `macos/`: `com.ibm.bob.mobileconfig` MDM configuration profile.
- `windows/`: `IBMBobPolicy.admx` / `IBMBobPolicy.adml` Group Policy templates and `.reg` registry scripts.
