#!/usr/bin/env sh
# tools/lint.sh - Runs static analysis and linting across repository files
set -eu

echo "==> Running Linter Suite..."

# JSON Validation
echo "--> Validating JSON files..."
find . -name "*.json" -not -path "*/.git/*" -not -path "*/node_modules/*" | while read -r json_file; do
  if command -v python3 >/dev/null 2>&1; then
    python3 -m json.tool "$json_file" >/dev/null
  fi
done

# Shellcheck (if available)
if command -v shellcheck >/dev/null 2>&1; then
  echo "--> Running shellcheck..."
  find . -name "*.sh" -not -path "*/.git/*" | while read -r sh_file; do
    shellcheck --rcfile=.shellcheckrc "$sh_file"
  done
else
  echo "--> shellcheck not installed, skipping..."
fi

# Yamllint (if available)
if command -v yamllint >/dev/null 2>&1; then
  echo "--> Running yamllint..."
  yamllint -c .yamllint .
else
  echo "--> yamllint not installed, skipping..."
fi

echo "==> All lint checks completed successfully!"
exit 0
