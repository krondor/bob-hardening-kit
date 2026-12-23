#!/usr/bin/env sh
# tools/lint.sh - Runs static analysis and linting across repository files
set -eu

REQUIRE_TOOLS="${REQUIRE_TOOLS:-0}"

echo "==> Running Linter Suite (REQUIRE_TOOLS=${REQUIRE_TOOLS})..."

# 1. JSON Validation
echo "--> Validating JSON files..."
find . -name "*.json" -not -path "*/.git/*" -not -path "*/node_modules/*" | while read -r json_file; do
  if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$json_file" >/dev/null
  else
    if [ "$REQUIRE_TOOLS" = "1" ]; then
      echo "ERROR: python3 required for JSON validation but not found!" >&2
      exit 1
    fi
  fi
done

# 2. Shellcheck
if command -v shellcheck >/dev/null 2>&1; then
  echo "--> Running shellcheck..."
  find . -name "*.sh" -not -path "*/.git/*" | while read -r sh_file; do
    shellcheck --rcfile=.shellcheckrc "$sh_file"
  done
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

# 4. Ansible-lint (if ansible directory has tasks/roles)
if command -v ansible-lint >/dev/null 2>&1; then
  if [ -f "ansible/playbook.example.yml" ] || [ -d "ansible/roles" ]; then
    echo "--> Running ansible-lint..."
    ansible-lint -c .ansible-lint ansible/
  fi
fi

echo "==> All lint checks completed successfully!"
exit 0
