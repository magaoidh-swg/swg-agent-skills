# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Is the client running, does this desktop session have a display, and is the test character in
  the world according to the SERVER? Read only: changes nothing, sends no input.
.EXAMPLE
  powershell -NoProfile -File swg-status.ps1
.EXAMPLE
  powershell -NoProfile -File swg-status.ps1 -Json
#>
param([switch]$Json)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$cfg = Get-SwgConfig
$session = Get-SwgConsoleSession
$p = Get-SwgProcess
$rect = if ($p) { Get-SwgWindowRect $p } else { $null }
try { $state = Get-SwgCharacterState } catch { $state = [pscustomobject]@{ State = 'unknown'; Line = $null; Note = "$_" } }

$r = [ordered]@{
  settings         = $cfg.Path
  character        = $cfg.Character
  sessionAttached  = $session.Attached
  session          = "$($session.Name) id $($session.Id) $($session.State)"
  clientRunning    = [bool]$p
  clientPid        = if ($p) { $p.Id } else { $null }
  clientResponding = if ($p) { $p.Responding } else { $null }
  clientMemoryMB   = if ($p) { [int]($p.WorkingSet64 / 1MB) } else { $null }
  window           = if ($rect) { "$($rect.W) x $($rect.H) at $($rect.X),$($rect.Y)" } else { $null }
  server           = $state.State
  serverLine       = $state.Line
  note             = $state.Note
}
if ($Json) { [pscustomobject]$r | ConvertTo-Json; return }
[pscustomobject]$r | Format-List
if ($session.Attached -eq $false) { 'WARNING: this session is disconnected; the client cannot draw. Attach it to the console (tscon <session id> /dest:console, elevated) or reconnect.' }
if ($session.Attached -and $session.Remote) { 'NOTE: a remote-desktop session draws only while its viewer stays connected.' }
if ($state.State -eq 'in-world' -and -not $p) { 'WARNING: the server still has the character in the world but no client runs. Start the client (swg-start.ps1) and log out cleanly (swg-logout.ps1).' }
