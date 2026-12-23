# Agent Operating Guidelines (`AGENTS.md`)

This repository contains security hardening artifacts, policy templates, lifecycle hooks, and Ansible roles for IBM Bob. When working in this repository as an autonomous agent or interactive coding assistant (including Bob IDE and Bob Shell), you MUST strictly adhere to the following rules:

---

## 1. Grounded in Official Documentation
- **Read First**: Always consult [`bob-hardening-kit-plan.md`](bob-hardening-kit-plan.md), [`docs/contract.md`](docs/contract.md), and [`docs/reference/sources.md`](docs/reference/sources.md) before implementing changes.
- **Never Hallucinate**: Never invent policy names, setting keys, hook payload fields, or tool names. Every identifier must be grounded in official IBM Bob documentation.
- **Evidence Levels**: Explicitly tag claims, policies, and settings as `documented`, `observed`, or `unverified`. Where documentation is silent or contradictory, mark the item `unverified`.

---

## 2. Zero Real Sensitive Data (Synthetic Data Only)
- **Strictly Synthetic**: Never include real client names, employee names, production URLs, real IP addresses, valid credit card numbers, or real credentials.
- **Reserved Identifiers**: Use RFC 2606 domains (`example.com`, `example.org`), RFC 5737 IPs (`192.0.2.0/24`), published test card numbers (Luhn-valid test cards), and explicit placeholder tokens (`sk-test-SYNTHETIC-EXAMPLE-KEY`).
- **Scanner Hygiene**: Keep all test payloads under `fixtures/` and ensure scanner configurations allow synthetic test patterns without failing CI.

---

## 3. Hook Script & Code Invariants
- **Fail-Closed Intent**: Hook launchers and scripts must verify prerequisites (pattern file presence, script integrity) and exit `2` (deny) if an invariant fails, while acknowledging that Bob itself fails open if a script crashes or is deleted.
- **Zero-Dependency Core**: Maintain POSIX `/bin/sh` for Linux/macOS and pure PowerShell for Windows as the core hook runtimes. Python/Node scripts belong exclusively under `examples/`.
- **ASCII Compatibility**: Keep Windows PowerShell scripts strictly ASCII-encoded for PowerShell 5.1 compatibility.

---

## 4. Git Hygiene & Quality Gates
- **Small Atomic Commits**: Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`, `test:`).
- **Run Local Verifications**: Always run `tools/lint.sh` and `tools/test.sh` before reporting work as complete.
- **Update Accompanying Docs**: Update `docs/reference/support-matrix.md`, `CHANGELOG.md`, and `docs/review/ledger.md` whenever adding or modifying controls.
- **Ask on Ambiguity**: When requirements conflict or are ambiguous, stop and ask the user or record an ADR in `docs/decisions/`.
