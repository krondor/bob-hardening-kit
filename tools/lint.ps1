# tools/lint.ps1 - PowerShell script analysis and linting
[CmdletBinding()]
param (
    [switch]$Strict
)

$ErrorActionPreference = 'Stop'
Write-Host "==> Running PowerShell Linter Suite..."

if (Get-Command Invoke-ScriptAnalyzer -ErrorAction SilentlyContinue) {
    Write-Host "--> Running PSScriptAnalyzer..."
    $results = Invoke-ScriptAnalyzer -Path . -Settings ./PSScriptAnalyzerSettings.psd1 -Recurse
    if ($results) {
        $results | Format-Table -AutoSize
        throw "PSScriptAnalyzer found issues."
    }
} else {
    if ($Strict) {
        throw "PSScriptAnalyzer is required in strict mode but not installed."
    } else {
        Write-Host "--> PSScriptAnalyzer not installed, skipping in non-strict mode..."
    }
}

Write-Host "==> PowerShell lint checks completed successfully!"
