#!/usr/bin/env sh
# tools/verify_golden.sh - Validates character-for-character sync between platform/ static files and Ansible role templates
set -eu

echo "==> Running Golden-File Synchronization Verification..."

# In Wave 0, verify that the platform structure and expected golden targets are defined
PLATFORM_TARGETS="
platform/linux
platform/macos
platform/windows
"

for dir in $PLATFORM_TARGETS; do
  if [ ! -d "$dir" ]; then
    echo "ERROR: Missing platform directory: $dir" >&2
    exit 1
  fi
done

# Check if any static artifacts exist; if so, verify character-for-character match against role template
DIFF_COUNT=0
if [ -f "platform/linux/policy.json" ] && [ -f "ansible/roles/bob_hardening/templates/policy.json.j2" ]; then
  if ! cmp -s "platform/linux/policy.json" "ansible/roles/bob_hardening/templates/policy.json.j2"; then
    echo "ERROR: Golden-file drift detected between platform/linux/policy.json and Ansible template!" >&2
    DIFF_COUNT=$((DIFF_COUNT + 1))
  fi
fi

if [ "$DIFF_COUNT" -gt 0 ]; then
  echo "ERROR: $DIFF_COUNT golden-file pairs drifted!" >&2
  exit 1
fi

echo "--> Golden-file target directories and pairs verified (Wave 0 baseline intact)."
echo "==> Golden-file check passed!"
exit 0
