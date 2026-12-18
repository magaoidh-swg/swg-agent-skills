# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Start the client and wait until the SERVER says the test character is in the world.
.DESCRIPTION
  1. Checks this desktop session can draw (a disconnected remote-desktop session cannot).
  2. Refuses if a client already runs, unless -Restart (which kills it first; the character may
     then stay in the world until the new session logs it out).
  3. Watches the server's login record (Record in the settings file), starts the client, and
     waits for a login line for the test character. It does not just sleep.
  4. If the client exits first, prints the crash report's first lines and exits 2.
  5. Zooms the camera out (the default camera is too close) and takes a screenshot.
  Exit codes: 0 in the world, 1 precondition failed, 2 client exited, 3 timed out,
  4 started but no server record is configured (nothing confirms the login: look at the shot).
.PARAMETER TimeoutSec   How long to wait for the login line (default 240).
.PARAMETER ZoomOut      Mouse-wheel notches to zoom out after entering (default from settings, 0 = leave it).
.PARAMETER Restart      Kill a client that already runs, then start a new one.
.PARAMETER Out          Screenshot path (default <ShotsDir>\start.png).
.EXAMPLE
  powershell -NoProfile -File swg-start.ps1
#>
param([int]$TimeoutSec = 240, [int]$ZoomOut = -1, [switch]$Restart, [string]$Out = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$cfg = Get-SwgConfig
$Out = Get-SwgShotPath $Out 'start.png'
if ($ZoomOut -lt 0) { $ZoomOut = $cfg.ZoomOut }

$session = Get-SwgConsoleSession
if ($session.Attached -eq $false) {
  "NOT STARTED: session $($session.Id) is '$($session.Name)' $($session.State); a disconnected session has no display."
  "Fix (elevated, on that machine): tscon $($session.Id) /dest:console   then run this again."
  exit 1
}
if ($null -eq $session.Attached) { "note: could not read the session state ($($session.State)); continuing." }
if (-not (Test-Path -LiteralPath $cfg.Exe)) { "NOT STARTED: no client at $($cfg.Exe)"; exit 1 }
if (-not $cfg.Character) { "NOT STARTED: no Character in $($cfg.Path) and no avatarName in AutoLoginCfg"; exit 1 }

$running = Get-SwgProcess
if ($running) {
  if (-not $Restart) { "NOT STARTED: a client already runs (pid $($running.Id)). One agent drives it at a time. Use swg-status.ps1, or -Restart to kill it."; exit 1 }
  "killing running client pid $($running.Id)"
  Stop-Process -Id $running.Id -Force
  Start-Sleep -Seconds 2
}

$recorded = Test-SwgRecordConfigured
$watch = if ($recorded) { Start-SwgRecordWatch } else { $null }
try {
  $t0 = Get-Date
  "starting $($cfg.Exe) as $($cfg.Character)$(if ($recorded) { '; watching the server record' } else { '; NO server record configured' })"
  $p = Start-Process -FilePath $cfg.Exe -WorkingDirectory $cfg.ClientDir -PassThru
  if (-not $recorded) {
    # Without a server record nothing can say the character is in the world. Wait for a window,
    # take a picture, and say so plainly.
    while (((Get-Date) - $t0).TotalSeconds -lt 60 -and -not $p.HasExited -and -not (Get-SwgWindowRect)) { Start-Sleep -Seconds 2 }
    if ($p.HasExited) { "CLIENT EXITED with code $($p.ExitCode)."; Get-SwgCrashLines -Since $t0; exit 2 }
    & (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out
    'STARTED, NOT CONFIRMED: no Record in the settings file, so nothing from the server says the character is in the world. Look at the picture.'
    exit 4
  }
  $login = $null
  while (((Get-Date) - $t0).TotalSeconds -lt $TimeoutSec) {
    Start-Sleep -Seconds 2
    $login = Read-SwgRecordWatch -Watch $watch -For login
    if ($login) { break }
    if ($p.HasExited) {
      "CLIENT EXITED with code $($p.ExitCode) after $([int]((Get-Date) - $t0).TotalSeconds) s, before entering the world."
      Get-SwgCrashLines -Since $t0
      exit 2
    }
  }
  if (-not $login) {
    "TIMED OUT after $TimeoutSec s: the client runs (pid $($p.Id)) but the server recorded no login for $($cfg.Character)."
    'Look at the screen (swg-shot.ps1): a login error, character selection or creation, or the server down. The client is left running.'
    exit 3
  }
  "IN THE WORLD after $([int]((Get-Date) - $t0).TotalSeconds) s (pid $($p.Id)). Server line: $login"
} finally { Stop-SwgRecordWatch $watch }

# The world finishes drawing a little after the server records the login.
Start-Sleep -Seconds 8
if ($ZoomOut -gt 0) {
  try { & (Join-Path $PSScriptRoot 'swg-camera.ps1') -Zoom (-$ZoomOut) -NoShot | Out-Null }
  catch { "camera not zoomed: $_" }
}
& (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out
'Done. Do not leave it idle in the world: log out with swg-logout.ps1 when the check is over.'
exit 0
