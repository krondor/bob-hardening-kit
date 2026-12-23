# Contributor Guide

Thank you for contributing to the IBM Bob Hardening Kit. This repository provides enterprise-grade security hardening and compliance baselines.

---

## 1. Development & Contribution Workflow

1. **Branching**: Create feature branches from `main` using descriptive prefixes:
   - `feat/add-new-pattern`
   - `fix/posix-sh-escaping`
   - `task/<n>-<slug>`
2. **Conventional Commits**: Format commit messages according to [Conventional Commits](https://www.conventionalcommits.org/):
   - `feat(policy): add DisabledAutoApprovalGroups baseline`
   - `fix(hooks): handle whitespace in prompt payload`
   - `docs(reference): update support matrix for Shell 2.2.0`
3. **Repository Settings (Recommended Branch Protection)**:
   - Require pull request reviews before merging.
   - Require status checks (`ci`) to pass before merging.
   - Enforce linear history (squash or rebase merge).
   - Prohibit force pushes and branch deletions on `main`.

---

## 2. Adding or Modifying Patterns and Policies

1. **Policy Changes**: Verify the policy name and type against [`docs/reference/sources.md`](docs/reference/sources.md). If adding an unverified policy, tag it explicitly as `unverified` in [`docs/reference/support-matrix.md`](docs/reference/support-matrix.md).
2. **DLP Patterns**: Add regular expressions to `hooks/patterns.json`. Update both POSIX `sh` test fixtures and PowerShell test suites.
3. **Synthetic Data Only**: All test cases and examples must use RFC 2606 domains (`example.com`), RFC 5737 IPs, and published synthetic test tokens.

---

## 3. Testing & Linting

Run local quality checks before opening a pull request:

```bash
# Run all linters (yamllint, ansible-lint, shellcheck, markdownlint, JSON validation)
./tools/lint.sh

# Run hook and verification test suites
./tools/test.sh

# Verify shared contract adherence
./tools/verify_contract.sh
```

---

## 4. Pull Request Checklist

Before submitting a PR, ensure:
- [ ] Every policy or setting is traced to official Bob documentation or marked `unverified`.
- [ ] No real or client-identifying data is present (synthetic data only).
- [ ] `tools/lint.sh` and `tools/test.sh` pass locally.
- [ ] [`docs/reference/support-matrix.md`](docs/reference/support-matrix.md) is updated if support status changed.
- [ ] [`CHANGELOG.md`](CHANGELOG.md) contains an entry under `## [Unreleased]`.
- [ ] Architectural decisions are documented in `docs/decisions/` if applicable.
