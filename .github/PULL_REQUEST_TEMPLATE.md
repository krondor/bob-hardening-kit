## Pull Request Checklist

Please ensure your contribution meets all quality and governance gates before requesting review:

- [ ] **Documented & Grounded**: Every policy, setting key, or hook identifier is verified against official Bob documentation (`docs/reference/sources.md`) or marked `unverified`.
- [ ] **Synthetic Data Only**: Confirmed that NO real company, client, employee, or production credentials appear anywhere in the diff (RFC 2606 / RFC 5737 only).
- [ ] **Local Quality Gates**: Ran `./tools/lint.sh` and `./tools/test.sh` with zero errors.
- [ ] **Contract Compliance**: Ran `./tools/verify_contract.sh` to ensure compliance with `docs/contract.md`.
- [ ] **Support Matrix Updated**: Updated `docs/reference/support-matrix.md` if policy support or evidence levels changed.
- [ ] **Changelog Updated**: Added an entry under `## [Unreleased]` in `CHANGELOG.md`.

## Summary of Changes
A concise explanation of the changes made and the rationale behind them.
