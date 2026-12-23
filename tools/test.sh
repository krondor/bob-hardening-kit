#!/usr/bin/env sh
# tools/test.sh - Runs test suites across lifecycle hooks and policies
set -eu

echo "==> Running Test Suite..."

# 1. Run contract verification
./tools/verify_contract.sh

# 2. Run hook tests if present
TESTS_RUN=0
if [ -d "hooks/tests" ]; then
  echo "--> Running hook test suite..."
  for test_script in hooks/tests/*.sh; do
    if [ -f "$test_script" ] && [ -x "$test_script" ]; then
      "$test_script"
      TESTS_RUN=$((TESTS_RUN + 1))
    fi
  done
  echo "--> Executed $TESTS_RUN hook test scripts."
fi

echo "==> All test checks passed successfully!"
exit 0
