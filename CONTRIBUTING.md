# Contributor Guide

Thank you for contributing to the IBM Bob Hardening Kit. This repository provides enterprise-grade security hardening and compliance baselines.

---

## 1. Contributor Setup & Tooling

To set up your local development environment:

```bash
# Clone the repository
git clone https://github.com/IBM/bob-hardening-kit.git
cd bob-hardening-kit

# Install pre-commit hooks (optional but recommended)
pip install pre-commit yamllint
pre-commit install
```

---

## 2. Development & Contribution Workflow

1. **Branching**: Create feature branches from `main` using descriptive prefixes:
   - `feat/<slug>`
   - `fix/<slug>`
   - `docs/<slug>`
   - `chore/<slug>`
   - `test/<slug>`
   - `task/<n>-<slug>`
2. **Conventional Commits**: Format commit messages according to [Conventional Commits](https://www.conventionalcommits.org/):
   - `feat(policy): add DisabledAutoApprovalGroups baseline`
   - `fix(hooks): handle whitespace in prompt payload`
   - `docs(reference): update support matrix for Shell 2.2.0`
3. **Repository Settings (Recommended Branch Protection)**:
   - Require pull request reviews before merging.
   - Require status checks (`Lint & Contract Verification`, `Hook Test Suite (Linux)`, `Hook Test Suite (macOS)`, `Hook Test Suite (Windows)`) to pass.
   - Enforce linear history (squash or rebase merge).
   - Prohibit force pushes and branch deletions on `main`.

---

## 3. Adding or Modifying Patterns and Policies

1. **Policy Changes**: Verify the policy name and type against [`docs/reference/sources.md`](docs/reference/sources.md). If adding an unverified policy, tag it explicitly as `unverified` in [`docs/reference/support-matrix.md`](docs/reference/support-matrix.md).
2. **DLP Patterns**: Add regular expressions to `hooks/patterns.json`. Update both POSIX `sh` test fixtures and PowerShell test suites.
3. **Synthetic Data Only**: All test cases and examples must use RFC 2606 domains (`example.com`), RFC 5737 IPs, and published synthetic test tokens.
4. **PowerShell ASCII Compliance**: Keep Windows PowerShell scripts strictly ASCII-encoded for PowerShell 5.1 compatibility.

---

## 4. Testing & Linting

Run local quality checks before opening a pull request:

```bash
# Run all linters (yamllint, ansible-lint, shellcheck, JSON validation)
./tools/lint.sh

# Run hook and verification test suites
./tools/test.sh

# Verify shared contract adherence
./tools/verify_contract.sh
```

---

## 5. Pull Request Checklist

Before submitting a PR, ensure:
- [ ] **Documented & Grounded**: Every policy, setting key, or hook identifier is verified against official Bob documentation (`docs/reference/sources.md`) or marked `unverified`.
- [ ] **Synthetic Data Only**: Confirmed that NO real company, client, employee, or production credentials appear anywhere in the diff (RFC 2606 / RFC 5737 only).
- [ ] **Local Quality Gates**: Ran `./tools/lint.sh` and `./tools/test.sh` with zero errors.
- [ ] **Contract Compliance**: Ran `./tools/verify_contract.sh` to ensure compliance with `docs/contract.md`.
- [ ] **Support Matrix & Changelog**: Updated `docs/reference/support-matrix.md` and added an entry under `## [Unreleased]` in `CHANGELOG.md` if behavior or support status changed.
