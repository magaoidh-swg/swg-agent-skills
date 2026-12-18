# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Low-level input to the game window: click a point, type text, press named keys, or tap keys by
  virtual-key code (hotkeys). Then a screenshot unless -NoShot. Do not steer a character with it:
  place characters server-side (see the skill's hard rules).
.DESCRIPTION
  -Click "x,y" is in the game window's own pixels (as in an unscaled swg-shot.ps1 picture), not
  screen pixels. -Keys takes names: {ENTER} {ESC} {TAB} {BACKSPACE} {SPACE} {UP} {DOWN} {LEFT}
  {RIGHT} {DELETE} {HOME} {END}, several in a row. -Vk taps virtual-key codes held for -HoldMs
  (0x12 Alt; never movement keys: a character is placed server-side, not steered). Order: click,
  type, keys, vk.
  Typed letters act as hotkeys when the chat input does not have focus: use swg-say.ps1 for chat.
  -Vk with PointerKey (Alt) is refused while the game shows a pointer: the tap toggles the
  client's interface mode and hides an open game window without answering it (the client shows
  it again later). Answer or close the window first: click its button, {ENTER} for its default
  button, {ESC} to close. -Force taps it anyway, to leave pointer mode with no window open.
.EXAMPLE
  swg-input.ps1 -Keys "{ESC}"
.EXAMPLE
  swg-input.ps1 -Click "640,360" -Double
.EXAMPLE
  swg-input.ps1 -Vk 0x12 -Force          # leave pointer mode (Alt) with no window open
#>
param([string]$Click = '', [switch]$Double, [switch]$Right, [string]$Type = '', [string]$Keys = '',
  [int[]]$Vk = @(), [int]$HoldMs = 120, [double]$Wait = 1.5, [switch]$NoShot, [string]$Out = '', [switch]$Force)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$Out = Get-SwgShotPath $Out 'input.png'
$p = Set-SwgForeground
if ($Click) { Send-SwgClick -Process $p -At $Click -Right:$Right -Double:$Double }
if ($Type) { Send-SwgText $Type }
if ($Keys) { Send-SwgKeys $Keys }
if ($Vk.Count) {
  Assert-SwgForeground
  $pk = (Get-SwgConfig).PointerKey
  if ($pk -and ($Vk -contains $pk) -and -not $Force) {
    $r = Get-SwgWindowRect $p; $cx = $r.X + [int]($r.W / 2); $cy = $r.Y + [int]($r.H / 2)
    Assert-SwgPointer $cx $cy
    [void][SwgNative]::SetCursorPos($cx, $cy); Start-Sleep -Milliseconds 150
    if (Test-SwgPointerShowing) {
      throw "The game already shows a pointer (a game window may be open). A PointerKey tap would hide that window without answering it, and the client shows it again later. No keys were tapped. Answer or close the window first (click its button, {ENTER} for its default button, {ESC}); -Force only to leave pointer mode with no window open."
    }
  }
  foreach ($k in $Vk) { [SwgNative]::KeyDown([byte]$k); Start-Sleep -Milliseconds $HoldMs; [SwgNative]::KeyUp([byte]$k); Start-Sleep -Milliseconds 200 }
}
Start-Sleep -Milliseconds ([int]($Wait * 1000))
if (-not $NoShot) { & (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out }
