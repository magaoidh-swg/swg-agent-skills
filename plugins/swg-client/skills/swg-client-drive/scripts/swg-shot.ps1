# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Screenshot the game window (its picture only, no title bar), optionally cropped to a region,
  with boxes blurred, and scaled.
.DESCRIPTION
  Coordinates for -Region and -Blur are in the game window's own pixels (0,0 = top left of the
  picture). Measure them on an unscaled shot first. Blur boxes are pixelated so text under them
  cannot be read back; they apply before the crop. -Screen captures the whole primary screen
  instead (works with no client running).
  Capturing brings the game window to the front, so another window on top is not captured
  instead; it sends no key or click.
.EXAMPLE
  powershell -NoProfile -File swg-shot.ps1
.EXAMPLE
  # the chat box only, with one line blurred
  swg-shot.ps1 -Region "0,420,520,300" -Blur "10,600,500,20" -Out chat.png
#>
param(
  [string]$Out = '',
  [string]$Region = '',
  [string[]]$Blur = @(),
  [double]$Scale = 1.0,
  [switch]$Screen
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$Out = Get-SwgShotPath $Out 'shot.png'
if ($Screen) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $rect = [pscustomobject]@{ X = $b.X; Y = $b.Y; W = $b.Width; H = $b.Height }
} else {
  $p = Get-SwgProcess
  if (-not $p) { 'The client is not running. Use -Screen for the whole screen.'; exit 1 }
  $rect = Get-SwgWindowRect $p
  if (-not $rect -or $rect.W -le 0) { 'The client has no window yet.'; exit 1 }
  [void](Set-SwgForeground)
}
Save-SwgImage -X $rect.X -Y $rect.Y -W $rect.W -H $rect.H -Out $Out -Region $Region -Blur $Blur -Scale $Scale
