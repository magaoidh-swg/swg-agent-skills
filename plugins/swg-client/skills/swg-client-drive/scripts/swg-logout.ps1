# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Log the test character out cleanly and close the client, confirmed by the SERVER.
.DESCRIPTION
  1. Stop any swg-keepalive (a mouse move cancels /logout).
  2. Watch the server's logout record (Record in the settings file).
  3. Optionally type a command first (-Before "/sit": some servers cancel /logout unless the
     character sits), then /logout, then touch nothing while the server counts down.
  4. Wait for the character's logout record, then close the client at once: a client that
     auto-logs in reaches the login screen and enters again within seconds.
  5. Confirm the client is gone and the server's last record for the character is a logout.
  If no client runs but the server still has the character in the world (a dropped client),
  start one with swg-start.ps1 and run this again.
  Exit codes: 0 logged out and closed, 1 precondition, 3 no logout record in time (the client is
  left running: look at the shot, then run this again), 4 no server record configured.
.PARAMETER TimeoutSec  How long to wait for the logout record (default 180).
.PARAMETER ChatAt      The chat input box, "x,y" in game-window pixels (default from settings).
.PARAMETER Enter       Open chat with Enter instead of a click (when the mouse is blocked; close
                       open windows first).
.PARAMETER Before      A line typed before /logout, such as "/sit".
.PARAMETER Out         Screenshot path (default <ShotsDir>\logout.png).
.EXAMPLE
  powershell -NoProfile -File swg-logout.ps1
.EXAMPLE
  powershell -NoProfile -File swg-logout.ps1 -Before "/sit"
#>
param([int]$TimeoutSec = 180, [string]$ChatAt = '', [switch]$Enter, [string]$Before = '', [string]$Out = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$cfg = Get-SwgConfig
$Out = Get-SwgShotPath $Out 'logout.png'
if (-not $ChatAt) { $ChatAt = $cfg.ChatAt }
Stop-SwgKeepalive
if (-not (Test-SwgRecordConfigured)) { 'NOT DONE: no Record in the settings file, so nothing can confirm the logout. Log out by hand and check the server.'; exit 4 }

$p = Get-SwgProcess
$state = Get-SwgCharacterState
"server: $($cfg.Character) is $($state.State)"
if (-not $p) {
  if ($state.State -eq 'in-world') { 'NO CLIENT, but the server has the character in the world. Run swg-start.ps1, then this again.'; exit 1 }
  'No client runs and the character is not in the world. Nothing to do.'; exit 0
}
if ($state.State -eq 'logged-out') {
  # Not in the world: the client sits at a login or character screen. Close it before it enters.
  Stop-Process -Id $p.Id -Force
  "The server already had the character logged out; client pid $($p.Id) closed."
  exit 0
}

$watch = Start-SwgRecordWatch
try {
  if ($Before) {
    [void](Open-SwgChat -ChatAt $ChatAt -Enter:$Enter)
    Send-SwgText $Before; Start-Sleep -Milliseconds 200; Send-SwgKeys '{ENTER}'; Start-Sleep -Seconds 2
  }
  # A pointer turned on here stays on: any key after /logout would cancel the countdown.
  [void](Open-SwgChat -ChatAt $ChatAt -Enter:$Enter)
  Send-SwgText '/logout'; Start-Sleep -Milliseconds 200
  Send-SwgKeys '{ENTER}'
  $t0 = Get-Date
  "typed /logout at $($t0.ToString('HH:mm:ss')); touching nothing while the server counts down"
  Start-Sleep -Seconds 5
  & (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out   # a capture sends no input
  $ev = $null
  while (((Get-Date) - $t0).TotalSeconds -lt $TimeoutSec) {
    $ev = Read-SwgRecordWatch -Watch $watch -For logout
    if ($ev) { break }
    if ($p.HasExited) { break }
    Start-Sleep -Seconds 1
  }
  if ($ev) {
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    "LOGOUT RECORDED $([int]((Get-Date) - $t0).TotalSeconds) s after /logout; client pid $($p.Id) closed. Server line: $ev"
  } elseif ($p.HasExited) {
    "The client exited by itself before a logout record (code $($p.ExitCode))."
    Get-SwgCrashLines -Since $t0
  } else {
    "TIMED OUT after $TimeoutSec s with no logout record. The client is left running (pid $($p.Id)); see $Out."
    'Likely: something moved the mouse or pressed a key and cancelled the countdown, the chat input was already open, or the server wants the character seated (-Before "/sit"). Run this again.'
    exit 3
  }
} finally { Stop-SwgRecordWatch $watch }

Start-Sleep -Seconds 3
$left = Get-SwgProcess
$after = Get-SwgCharacterState
"client running: $([bool]$left); server: $($after.State)"
if ($left) { Stop-Process -Id $left.Id -Force; "a client was still running (pid $($left.Id)); closed" }
if ($after.State -ne 'logged-out') { 'WARNING: the server does not show the character logged out. Check with swg-status.ps1.'; exit 3 }
exit 0
