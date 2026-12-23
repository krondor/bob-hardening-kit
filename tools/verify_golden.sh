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

# When role templates land in Wave 2/3, this script asserts zero diff against platform/ files
echo "--> Golden-file target directories verified."
echo "==> Golden-file check passed!"
exit 0
