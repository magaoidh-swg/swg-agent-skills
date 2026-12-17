# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Keep the test character from idling out while an agent works between steps: a two-pixel mouse
  nudge to the game window every -Every seconds. Stops by itself when the client exits or after
  -MaxMinutes. Run it in the background; swg-logout.ps1 stops it first (a nudge cancels /logout).
.DESCRIPTION
  This does not make leaving the client in the world acceptable: log out when the work is done.
.EXAMPLE
  Start-Process powershell -ArgumentList '-NoProfile','-File','swg-keepalive.ps1' -WindowStyle Hidden
#>
param([int]$Every = 45, [int]$MaxMinutes = 60)
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$n = 0; $end = (Get-Date).AddMinutes($MaxMinutes)
while ((Get-Date) -lt $end) {
  $g = Get-SwgProcess
  if (-not $g) { "client gone after $n nudges"; return }
  if ([SwgNative]::GetForegroundWindow() -ne $g.MainWindowHandle) { [void][SwgNative]::SetForegroundWindow($g.MainWindowHandle); Start-Sleep -Milliseconds 300 }
  [SwgNative]::mouse_event(0x0001, 2, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 120
  [SwgNative]::mouse_event(0x0001, -2, 0, 0, [UIntPtr]::Zero)
  $n++
  Start-Sleep -Seconds $Every
}
"stopped after $MaxMinutes minutes ($n nudges)"
