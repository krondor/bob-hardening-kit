#!/usr/bin/env sh
# tools/lint.sh - Runs static analysis and linting across repository files
set -eu

REQUIRE_TOOLS="${REQUIRE_TOOLS:-0}"

echo "==> Running Linter Suite (REQUIRE_TOOLS=${REQUIRE_TOOLS})..."

# 1. JSON Validation (safe single-file validation without overwriting)
echo "--> Validating JSON files..."
if command -v python3 >/dev/null 2>&1; then
  python3 -c '
import json, sys
for path in sys.argv[1:]:
    with open(path, "r", encoding="utf-8") as f:
        json.load(f)
' $(find . -name "*.json" -not -path "*/.git/*" -not -path "*/node_modules/*")
else
  if [ "$REQUIRE_TOOLS" = "1" ]; then
    echo "ERROR: python3 required for JSON validation but not found!" >&2
    exit 1
  fi
fi

# 2. Shellcheck
if command -v shellcheck >/dev/null 2>&1; then
  echo "--> Running shellcheck..."
  find . -name "*.sh" -not -path "*/.git/*" -exec shellcheck --rcfile=.shellcheckrc {} +
else
  if [ "$REQUIRE_TOOLS" = "1" ]; then
    echo "ERROR: shellcheck required in strict mode but not installed!" >&2
    exit 1
  else
    echo "--> shellcheck not installed, skipping in non-strict mode..."
  fi
fi

# 3. Yamllint
if command -v yamllint >/dev/null 2>&1; then
  echo "--> Running yamllint..."
  yamllint -c .yamllint .
else
  if [ "$REQUIRE_TOOLS" = "1" ]; then
    echo "ERROR: yamllint required in strict mode but not installed!" >&2
    exit 1
  else
    echo "--> yamllint not installed, skipping in non-strict mode..."
  fi
fi

# 4. Ansible-lint
if command -v ansible-lint >/dev/null 2>&1; then
  if [ -f "ansible/playbook.example.yml" ] || [ -d "ansible/roles" ]; then
    echo "--> Running ansible-lint..."
    ansible-lint -c .ansible-lint ansible/
  fi
else
  if [ "$REQUIRE_TOOLS" = "1" ] && { [ -f "ansible/playbook.example.yml" ] || [ -d "ansible/roles" ]; }; then
    echo "ERROR: ansible-lint required in strict mode but not installed!" >&2
    exit 1
  fi
fi

echo "==> All lint checks completed successfully!"
exit 0
