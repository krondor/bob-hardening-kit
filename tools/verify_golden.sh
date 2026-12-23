#!/usr/bin/env sh
# tools/verify_golden.sh - Validates character-for-character sync between platform/ static files and Ansible role templates
set -eu

cd "$(dirname "$0")/.."

echo "==> Running Golden-File Synchronization Verification..."

# Target directory verification for platform and ansible role scaffolding
REQUIRED_DIRS="
platform/linux
platform/macos
platform/windows
ansible/roles/bob_hardening/templates
"

for dir in $REQUIRED_DIRS; do
  if [ ! -d "$dir" ]; then
    echo "ERROR: Required golden-target directory $dir does not exist!" >&2
    exit 1
  fi
done

# List of defined golden file pairs (static platform file <-> Ansible template)
# Format: static_path|template_path
GOLDEN_PAIRS="
platform/linux/policy.json|ansible/roles/bob_hardening/templates/policy.json.j2
platform/macos/com.ibm.bob.mobileconfig|ansible/roles/bob_hardening/templates/com.ibm.bob.mobileconfig.j2
platform/windows/policy.reg|ansible/roles/bob_hardening/templates/policy.reg.j2
platform/windows/IBMBobPolicy.admx|ansible/roles/bob_hardening/templates/IBMBobPolicy.admx.j2
platform/windows/en-US/IBMBobPolicy.adml|ansible/roles/bob_hardening/templates/IBMBobPolicy.adml.j2
platform/macos/settings.json|ansible/roles/bob_hardening/templates/settings.json.j2
platform/linux/settings.json|ansible/roles/bob_hardening/templates/settings.json.j2
platform/windows/settings.json|ansible/roles/bob_hardening/templates/settings.json.j2
"

CHECKED_COUNT=0
DIFF_COUNT=0

for pair in $GOLDEN_PAIRS; do
  [ -z "$pair" ] && continue
  static_file="$(echo "$pair" | cut -d'|' -f1)"
  template_file="$(echo "$pair" | cut -d'|' -f2)"

  if [ -f "$static_file" ] && [ -f "$template_file" ]; then
    CHECKED_COUNT=$((CHECKED_COUNT + 1))
    if ! cmp -s "$static_file" "$template_file"; then
      echo "ERROR: Golden-file drift detected between $static_file and $template_file!" >&2
      DIFF_COUNT=$((DIFF_COUNT + 1))
    fi
  elif [ -f "$static_file" ] && [ ! -f "$template_file" ]; then
    echo "ERROR: Static file $static_file exists but Ansible template $template_file is missing!" >&2
    DIFF_COUNT=$((DIFF_COUNT + 1))
  elif [ ! -f "$static_file" ] && [ -f "$template_file" ]; then
    echo "ERROR: Ansible template $template_file exists but static file $static_file is missing!" >&2
    DIFF_COUNT=$((DIFF_COUNT + 1))
  fi
done

if [ "$DIFF_COUNT" -gt 0 ]; then
  echo "ERROR: $DIFF_COUNT golden-file pairs drifted or missing peer!" >&2
  exit 1
fi

if [ "$CHECKED_COUNT" -gt 0 ]; then
  echo "--> Verified $CHECKED_COUNT active golden-file pair(s) with zero drift."
else
  echo "--> Golden-file baseline verified: target directories ready, zero drift across defined pairs (Wave 0 baseline intact)."
fi

echo "==> Golden-file check passed!"
exit 0
