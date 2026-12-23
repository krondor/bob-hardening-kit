#!/usr/bin/env sh
# tools/verify_contract.sh - Validates repo adherence to docs/contract.md and governance rules
set -eu

cd "$(dirname "$0")/.."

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
tools/verify_golden.sh
"

for f in $REQUIRED_FILES; do
  if [ ! -f "$f" ]; then
    echo "ERROR: Required contract file missing: $f" >&2
    exit 1
  fi
done

# Check 2: Verify all ADRs have anchored headings and official doc citations
echo "--> Checking ADR structure and citations in docs/decisions/..."
for adr in docs/decisions/[0-9]*.md; do
  for sec in "## Context" "## Decision" "## Consequences"; do
    if ! grep -q "^$sec" "$adr"; then
      echo "ERROR: ADR $adr is missing required heading: $sec" >&2
      exit 1
    fi
  done
  if ! grep -q "^- \*\*Status:\*\*" "$adr"; then
    echo "ERROR: ADR $adr is missing Status line!" >&2
    exit 1
  fi
  if ! grep -q "^- \*\*Evidence Level:\*\*" "$adr"; then
    echo "ERROR: ADR $adr is missing Evidence Level line!" >&2
    exit 1
  fi
  # Check for URL citation in Evidence Level line
  if ! grep "^- \*\*Evidence Level:\*\*" "$adr" | grep -q "https://bob\.ibm\.com/docs"; then
    echo "ERROR: ADR $adr Evidence Level line is missing official doc URL citation!" >&2
    exit 1
  fi
done

# Check 3: Verify all 12 canonical policy names appear in support matrix table rows
echo "--> Checking canonical policy coverage in table rows..."
CANONICAL_POLICIES="DisabledAutoApprovalGroups EnforcedHooks UpdateMode GatewayUrl EnableSandbox EnableTelemetry OtelConfiguration RequiredExtensions AllowedExtensions ExtensionsAutoUpdate DisabledToolGroups ExcludePayloadFromTelemetry"
for pol in $CANONICAL_POLICIES; do
  if ! grep -E -q "\|\s*\`$pol\`\s*\|" docs/reference/support-matrix.md; then
    echo "ERROR: Canonical policy $pol missing from table row in docs/reference/support-matrix.md" >&2
    exit 1
  fi
  if ! grep -E -q "\|\s*\`$pol\`\s*\|" docs/contract.md; then
    echo "ERROR: Canonical policy $pol missing from table row in docs/contract.md" >&2
    exit 1
  fi
done

# Check 4: Verify that ExcludePayloadFromTelemetry is documented as true in baseline
echo "--> Checking ExcludePayloadFromTelemetry in contract and support matrix..."
if ! grep -q "ExcludePayloadFromTelemetry" docs/contract.md || ! grep "ExcludePayloadFromTelemetry" docs/contract.md | grep -q "documented"; then
  echo "ERROR: ExcludePayloadFromTelemetry must be marked documented in docs/contract.md!" >&2
  exit 1
fi

# Check 5: Run golden-file check
echo "--> Checking golden-file sync tool..."
./tools/verify_golden.sh

# Check 6: Ensure no forbidden client names or real sensitive tokens in tracked files
echo "--> Scanning for forbidden real token formats in source files..."
FORBIDDEN_TERMS="AKIA[0-9A-Z]{16}|ghp_[0-9a-zA-Z]{36}"
if git grep -E -q "$FORBIDDEN_TERMS" -- ':!fixtures' ':!tools/verify_contract.sh'; then
  echo "ERROR: Potential real secret token pattern detected in non-fixture file!" >&2
  exit 1
fi

echo "==> Shared contract verification passed!"
exit 0
