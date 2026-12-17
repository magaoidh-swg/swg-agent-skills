# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Read a game server's log, read only, from sources named in a settings file, and optionally
  filter the lines here.
.DESCRIPTION
  Each source is a command (an array: program, then arguments) that PRINTS log lines, usually
  over ssh with key authentication. {lines} is replaced with -Lines. The filter (-Match) runs on
  this machine, never in a remote shell, so nothing typed here reaches the server's shell.

  Read only, twice over: use an ssh account that can only read where you can (a log reader, not
  root), and this script refuses a source whose words include a command that changes things
  (restart, stop, kill, rm, mv, sed -i, tee, redirection, ...). The refusal is a guard against
  mistakes in the settings, not a sandbox.

  Settings: the path in SWG_SERVER_LOGS_CONFIG, else %APPDATA%\swg-client\server-logs.psd1
  (example: server-logs.example.psd1 beside this script). Keep it outside any repository.
  Logs carry real players' names and client addresses: redact before quoting them anywhere public.
.EXAMPLE
  server-logs.ps1 -List
.EXAMPLE
  server-logs.ps1 -Source game -Lines 500 -Match 'FATAL|ERROR'
#>
param(
  [string]$Source = '',
  [ValidateRange(1, 200000)][int]$Lines = 200,
  [string]$Match = '',
  [switch]$List
)
$ErrorActionPreference = 'Stop'
$cfgPath = if ($env:SWG_SERVER_LOGS_CONFIG) { $env:SWG_SERVER_LOGS_CONFIG } else { Join-Path $env:APPDATA 'swg-client\server-logs.psd1' }
if (-not (Test-Path -LiteralPath $cfgPath)) { throw "No settings file at $cfgPath. Copy server-logs.example.psd1 there (or set SWG_SERVER_LOGS_CONFIG) and fill it in." }
$cfg = Import-PowerShellDataFile -LiteralPath $cfgPath
$sources = $cfg.Sources
if (-not $sources -or $sources.Count -eq 0) { throw "No Sources in $cfgPath." }
if ($List -or -not $Source) {
  foreach ($k in ($sources.Keys | Sort-Object)) { '{0,-16} {1}' -f $k, (($sources[$k] | ForEach-Object { "$_" }) -join ' ') }
  return
}
if (-not $sources.ContainsKey($Source)) { throw "Unknown source '$Source'. Known: $(($sources.Keys | Sort-Object) -join ', ')" }

$cmd = @($sources[$Source] | ForEach-Object { "$_".Replace('{lines}', "$Lines") })
# Words that change things. Checked on every word of the command, remote part included.
$deny = '^(rm|rmdir|mv|cp|dd|tee|truncate|shred|chmod|chown|kill|pkill|killall|reboot|shutdown|halt|systemctl|service|restart|stop|start|up|down|prune|sh|bash|sudo|su|sed|perl|python3?|psql|sqlplus|mysql|redis-cli|curl|wget|scp|rsync)$'
$words = @($cmd | ForEach-Object { $_ -split '\s+' } | Where-Object { $_ })
foreach ($t in $words) {
  if ($t -match $deny -or $t -match '[;&|<>`$]') {
    throw "Refused: source '$Source' contains '$t', which can change things or hand a line to a shell. A source only prints log lines."
  }
}
$ErrorActionPreference = 'Continue'  # stderr is not an error by itself; the exit code is
$rest = if ($cmd.Count -gt 1) { $cmd[1..($cmd.Count - 1)] } else { @() }
$out = & $cmd[0] @rest 2>&1
if ($LASTEXITCODE -ne 0) { throw "$($cmd[0]) failed ($LASTEXITCODE): $($out | Select-Object -First 3)" }
$out = $out | ForEach-Object { "$_" }
if ($Match) { $out | Where-Object { $_ -match $Match } } else { $out }
