# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Move the game camera: zoom with the mouse wheel, turn with a relative mouse move. Then a
  screenshot of the window, unless -NoShot.
.DESCRIPTION
  -Zoom: wheel notches, negative zooms OUT (the default camera is too close; -12 is a good start).
  -Dx/-Dy: relative mouse move in pixels; how far that turns depends on the client's mouse
  settings (about 325 pixels turned 90 degrees on one 1280 x 720 client). Measure yours.
  -Click left|right|double clicks where the pointer ends (selects what is under it).
  Any mouse move cancels a /logout in progress: never run this during swg-logout.ps1.
  While a pointer mode is on (some clients toggle it with Alt), a move moves the pointer and
  does not turn the view: toggle it off first.
.EXAMPLE
  swg-camera.ps1 -Zoom -12
.EXAMPLE
  swg-camera.ps1 -Dx 325
#>
param([int]$Zoom = 0, [int]$Dx = 0, [int]$Dy = 0, [ValidateSet('', 'left', 'right', 'double')][string]$Click = '',
  [double]$Wait = 1.0, [switch]$NoShot, [string]$Out = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$Out = Get-SwgShotPath $Out 'camera.png'
$p = Set-SwgForeground
$rect = Get-SwgWindowRect $p
# The pointer must be over the picture for the wheel to reach the camera.
$cx = $rect.X + [int]($rect.W / 2); $cy = $rect.Y + [int]($rect.H / 2)
Assert-SwgPointer $cx $cy
[void][SwgNative]::SetCursorPos($cx, $cy)
Start-Sleep -Milliseconds 150
if ($Zoom -ne 0) {
  $step = if ($Zoom -lt 0) { -120 } else { 120 }
  for ($i = 0; $i -lt [Math]::Abs($Zoom); $i++) { [SwgNative]::mouse_event(0x0800, 0, 0, $step, [UIntPtr]::Zero); Start-Sleep -Milliseconds 120 }
}
if ($Dx -ne 0 -or $Dy -ne 0) {
  $steps = 10
  for ($i = 0; $i -lt $steps; $i++) { [SwgNative]::mouse_event(0x0001, [int]($Dx / $steps), [int]($Dy / $steps), 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 30 }
  Start-Sleep -Milliseconds 300
}
function Send-Press([uint32]$down, [uint32]$up) { [SwgNative]::mouse_event($down, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 90; [SwgNative]::mouse_event($up, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 120 }
switch ($Click) {
  'left' { Send-Press 0x0002 0x0004 }
  'double' { Send-Press 0x0002 0x0004; Send-Press 0x0002 0x0004 }
  'right' { Send-Press 0x0008 0x0010 }
}
Start-Sleep -Milliseconds ([int]($Wait * 1000))
"camera: zoom $Zoom, turn $Dx,$Dy, click '$Click'"
if (-not $NoShot) { & (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out }
