# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Check the scripts that skills carry: PowerShell's parser over every .ps1/.psm1/.psd1, then
  PSScriptAnalyzer (errors fail, warnings are printed) when it is installed, and `node --check`
  over every .mjs. Runs no script. Used by CI; run it locally before a pull request:
    pwsh -NoProfile -File scripts/check-scripts.ps1
#>
param([string]$Root = (Join-Path $PSScriptRoot '..'))
$ErrorActionPreference = 'Stop'
$plugins = Join-Path $Root 'plugins'
$bad = 0

$ps = @(Get-ChildItem -LiteralPath $plugins -Recurse -File | Where-Object { $_.Extension -in '.ps1', '.psm1', '.psd1' })
foreach ($f in $ps) {
  $tokens = $null; $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
  foreach ($e in $errors) { "error: $($f.Name):$($e.Extent.StartLineNumber): $($e.Message)"; $bad++ }
}
"parsed $($ps.Count) PowerShell file(s)"

if (Get-Module -ListAvailable PSScriptAnalyzer) {
  Import-Module PSScriptAnalyzer
  $settings = Join-Path $Root 'PSScriptAnalyzerSettings.psd1'
  $found = @(Invoke-ScriptAnalyzer -Path $plugins -Recurse -Settings $settings)
  foreach ($r in $found) {
    "$($r.Severity.ToString().ToLower()): $($r.ScriptName):$($r.Line): $($r.RuleName): $($r.Message)"
    if ($r.Severity -eq 'Error' -or $r.Severity -eq 'ParseError') { $bad++ }
  }
  "PSScriptAnalyzer $((Get-Module PSScriptAnalyzer).Version): $($found.Count) finding(s)"
} else { 'PSScriptAnalyzer is not installed; skipped' }

$js = @(Get-ChildItem -LiteralPath $plugins -Recurse -File -Filter *.mjs | Where-Object { $_.FullName -notmatch 'node_modules' })
foreach ($f in $js) {
  & node --check $f.FullName
  if ($LASTEXITCODE -ne 0) { "error: $($f.Name): node --check failed"; $bad++ }
}
"checked $($js.Count) JavaScript file(s)"

if ($bad) { "$bad problem(s)"; exit 1 }
'scripts OK'
