# ADR 001: Hook Runtime Selection and Pattern Sharing

- **Status:** Accepted
- **Evidence Level:** `documented` (`https://bob.ibm.com/docs/ide/configuration/lifecycle-hooks`, `https://bob.ibm.com/docs/shell/configuration/lifecycle-hooks`, Bob IDE 2.4.0, Bob Shell 2.2.0)

## Context
Bob lifecycle hooks (`UserPromptSubmit`, `PreToolUse`) execute locally on developer workstations to inspect prompts and tool arguments before model transmission or tool invocation. Enterprise fleets contain mixed Linux, macOS, and Windows systems. Heavy dependencies (e.g. Python runtimes, Node.js packages, compiled binaries) introduce installation friction, supply-chain surface, and version incompatibilities.

## Decision
1. Implement native, zero-dependency hook scripts:
   - macOS and Linux: POSIX `/bin/sh` using standard utilities (`grep`, `awk`, `sed`).
   - Windows: Pure PowerShell 5.1+ / 7+ script.
2. Maintain a single, shared, platform-independent regular expression pattern file: `hooks/patterns.json`.
3. Provide secondary stub examples in Python and Node.js under `examples/` for teams with existing language-specific DLP pipelines, while maintaining native shell scripts as the supported reference implementation.

## Consequences
- Hooks run immediately without requiring local runtime or package installations.
- Pattern updates are authored once in `hooks/patterns.json` and immediately effective on all platforms.
- Windows scripts must be strictly ASCII-compatible for PowerShell 5.1 compatibility.
