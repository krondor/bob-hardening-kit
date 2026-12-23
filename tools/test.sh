#!/usr/bin/env sh
# tools/test.sh - Runs test suites across lifecycle hooks and policies
set -eu

echo "==> Running Test Suite..."

# Run contract verification
./tools/verify_contract.sh

# Run hook tests if present
if [ -d "hooks/tests" ]; then
  echo "--> Running hook test suite..."
  for test_script in hooks/tests/*.sh; do
    if [ -x "$test_script" ]; then
      "$test_script"
    fi
  done
fi

echo "==> All tests passed!"
exit 0
