# tools/test.ps1 - PowerShell test runner
[CmdletBinding()]
param ()

$ErrorActionPreference = 'Stop'
Write-Host "==> Running Windows PowerShell Test Suite..."

# 1. Run PowerShell linting
& "$PSScriptRoot/lint.ps1"

# 2. Run hook tests if present
$hookTests = Get-ChildItem -Path "$PSScriptRoot/../hooks/tests" -Filter "*.ps1" -ErrorAction SilentlyContinue
if ($hookTests) {
    Write-Host "--> Executing $($hookTests.Count) PowerShell hook tests..."
    foreach ($test in $hookTests) {
        Write-Host "--> Running $($test.Name)..."
        & $test.FullName
    }
} else {
    Write-Host "--> No PowerShell test scripts found in hooks/tests."
}

Write-Host "==> All PowerShell tests passed!"
