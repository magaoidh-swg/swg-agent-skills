# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Low-level input to the game window: click a point, type text, press named keys, or tap keys by
  virtual-key code (movement and hotkeys). Then a screenshot unless -NoShot.
.DESCRIPTION
  -Click "x,y" is in the game window's own pixels (as in an unscaled swg-shot.ps1 picture), not
  screen pixels. -Keys takes names: {ENTER} {ESC} {TAB} {BACKSPACE} {SPACE} {UP} {DOWN} {LEFT}
  {RIGHT} {DELETE} {HOME} {END}, several in a row. -Vk taps virtual-key codes held for -HoldMs
  (0x57 W, 0x53 S, 0x41 A, 0x44 D, 0x12 Alt). Order: click, type, keys, vk.
  Typed letters act as hotkeys when the chat input does not have focus: use swg-say.ps1 for chat.
.EXAMPLE
  swg-input.ps1 -Keys "{ESC}"
.EXAMPLE
  swg-input.ps1 -Click "640,360" -Double
.EXAMPLE
  swg-input.ps1 -Vk 0x57 -HoldMs 800     # walk forward a little
#>
param([string]$Click = '', [switch]$Double, [switch]$Right, [string]$Type = '', [string]$Keys = '',
  [int[]]$Vk = @(), [int]$HoldMs = 120, [double]$Wait = 1.5, [switch]$NoShot, [string]$Out = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$Out = Get-SwgShotPath $Out 'input.png'
$p = Set-SwgForeground
if ($Click) { Send-SwgClick -Process $p -At $Click -Right:$Right -Double:$Double }
if ($Type) { Send-SwgText $Type }
if ($Keys) { Send-SwgKeys $Keys }
if ($Vk.Count) {
  Assert-SwgForeground
  foreach ($k in $Vk) { [SwgNative]::KeyDown([byte]$k); Start-Sleep -Milliseconds $HoldMs; [SwgNative]::KeyUp([byte]$k); Start-Sleep -Milliseconds 200 }
}
Start-Sleep -Milliseconds ([int]($Wait * 1000))
if (-not $NoShot) { & (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out }
