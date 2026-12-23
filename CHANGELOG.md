# Changelog

All notable changes to the IBM Bob Hardening Kit are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Added
- **Wave 0 Baseline**: Initial repository scaffolding, contributor guidelines, and security policies.
- **Shared Contract**: `docs/contract.md` defining canonical variable/policy names, hook payload schemas, exit code invariants, and synthetic data conventions.
- **Documentation Baseline (Task 0a)**: `docs/reference/sources.md`, `docs/reference/support-matrix.md`, and `docs/reference/control-surfaces.md` grounded in live IBM Bob documentation (IDE 2.4.0, Shell 2.2.0).
- **Architectural Decision Records**: Initial ADRs 001–005 covering hook runtimes, layered policy enforcement, auto-approval defaults, workspace containment, and `AGENTS.md` defaults.
- **Review Gauntlet**: `docs/review/bars.md` and `docs/review/ledger.md` tracking CSO, Automation Architect, and Developer review rounds.
- **Quality Gates & CI**: Multi-linter configuration (`yamllint`, `ansible-lint`, `shellcheck`, `PSScriptAnalyzer`, `markdownlint`) and GitHub Actions workflow skeleton.

*Tested with: IBM Bob IDE 2.4.0, IBM Bob Shell 2.2.0, Bob Self-Hosted Backend 2.0.0.*
