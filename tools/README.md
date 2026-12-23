# Tooling and CI Scripts (`tools/`)

This directory contains standalone helper scripts used for repository linting, testing, contract verification, and endpoint auditing.

## Key Scripts
- `lint.sh`: Runs all static analyzers (`yamllint`, `ansible-lint`, `shellcheck`, `markdownlint`, JSON validation).
- `test.sh`: Executes hook test suites and unit tests.
- `verify_contract.sh`: Validates repo adherence to `docs/contract.md`.
