#!/usr/bin/env sh
# tools/verify_contract.sh - Validates repo adherence to docs/contract.md and governance rules
set -eu

echo "==> Verifying Shared Contract Compliance..."

# Check 1: Ensure required files exist
REQUIRED_FILES="
docs/contract.md
docs/reference/sources.md
docs/reference/support-matrix.md
docs/reference/control-surfaces.md
docs/review/bars.md
docs/review/ledger.md
docs/decisions/README.md
README.md
AGENTS.md
CONTRIBUTING.md
SECURITY.md
CHANGELOG.md
"

for f in $REQUIRED_FILES; do
  if [ ! -f "$f" ]; then
    echo "ERROR: Required contract file missing: $f" >&2
    exit 1
  fi
done

# Check 2: Ensure no forbidden client names or real sensitive tokens in tracked files
FORBIDDEN_TERMS="AKIA[0-9A-Z]{16}|ghp_[0-9a-zA-Z]{36}"
if git grep -E -q "$FORBIDDEN_TERMS" -- ':!fixtures' ':!tools/verify_contract.sh'; then
  echo "ERROR: Potential real secret token pattern detected in non-fixture file!" >&2
  exit 1
fi

echo "==> Shared contract verification passed!"
exit 0
