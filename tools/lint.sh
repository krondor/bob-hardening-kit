#!/usr/bin/env sh
# tools/lint.sh - Runs static analysis and linting across repository files
set -eu

cd "$(dirname "$0")/.."

REQUIRE_TOOLS="${REQUIRE_TOOLS:-0}"

echo "==> Running Linter Suite (REQUIRE_TOOLS=${REQUIRE_TOOLS})..."

# 1. JSON Validation (safe single-file validation without overwriting)
echo "--> Validating JSON files..."
if command -v python3 >/dev/null 2>&1; then
  python3 -c '
import json, os, sys
errors = 0
for root, dirs, files in os.walk("."):
    if "/.git" in root or "/node_modules" in root or "/.bob" in root:
        continue
    for f in files:
        if f.endswith(".json"):
            p = os.path.join(root, f)
            try:
                with open(p, "r", encoding="utf-8") as fh:
                    json.load(fh)
            except Exception as e:
                print(f"ERROR parsing {p}: {e}", file=sys.stderr)
                errors += 1
if errors > 0:
    sys.exit(1)
'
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
