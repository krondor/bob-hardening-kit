#!/usr/bin/env sh
# tools/verify_contract.sh - Validates repo adherence to docs/contract.md and governance rules
set -eu

echo "==> Verifying Shared Contract Compliance..."

# Check 1: Ensure required contract and baseline files exist
REQUIRED_FILES="
docs/contract.md
docs/developer-guide.md
docs/control-surfaces.md
docs/reference/sources.md
docs/reference/support-matrix.md
docs/reference/control-surfaces.md
docs/review/bars.md
docs/review/ledger.md
docs/decisions/README.md
docs/decisions/001-hook-runtime-selection.md
docs/decisions/002-layered-enforcement-and-locking.md
docs/decisions/003-disabled-auto-approval-defaults.md
docs/decisions/004-workspace-containment-strategy.md
docs/decisions/005-agents-md-default-disabled.md
docs/decisions/006-platform-portability-and-golden-sync.md
README.md
AGENTS.md
CONTRIBUTING.md
SECURITY.md
CHANGELOG.md
CODE_OF_CONDUCT.md
"

for f in $REQUIRED_FILES; do
  if [ ! -f "$f" ]; then
    echo "ERROR: Required contract file missing: $f" >&2
    exit 1
  fi
done

# Check 2: Verify all ADRs have the required 5 sections
echo "--> Checking ADR structure in docs/decisions/..."
for adr in docs/decisions/[0-9]*.md; do
  for sec in "Status" "Context" "Decision" "Consequences" "Evidence Level"; do
    if ! grep -q "$sec" "$adr"; then
      echo "ERROR: ADR $adr is missing required section: $sec" >&2
      exit 1
    fi
  done
done

# Check 3: Verify canonical policy names appear in support matrix
echo "--> Checking canonical policy coverage in support-matrix.md..."
CANONICAL_POLICIES="DisabledAutoApprovalGroups EnforcedHooks UpdateMode GatewayUrl ExcludePayloadFromTelemetry"
for pol in $CANONICAL_POLICIES; do
  if ! grep -q "$pol" docs/reference/support-matrix.md; then
    echo "ERROR: Canonical policy $pol missing from docs/reference/support-matrix.md" >&2
    exit 1
  fi
done

# Check 4: Ensure no forbidden client names or real sensitive tokens in tracked files
echo "--> Scanning for forbidden real token formats in source files..."
FORBIDDEN_TERMS="AKIA[0-9A-Z]{16}|ghp_[0-9a-zA-Z]{36}"
if git grep -E -q "$FORBIDDEN_TERMS" -- ':!fixtures' ':!tools/verify_contract.sh'; then
  echo "ERROR: Potential real secret token pattern detected in non-fixture file!" >&2
  exit 1
fi

echo "==> Shared contract verification passed!"
exit 0
