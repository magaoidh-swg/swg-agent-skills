# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Type one line into the game's chat and send it: plain text is said aloud, a line starting
  with / is a command (/tell, /emote, ...).
.DESCRIPTION
  Clicks the chat input box (-ChatAt, game-window pixels; default from the settings file: measure
  it on a shot of your own client, it depends on the window size, the UI scale and where the
  chat window sits), types the line, presses Enter.
  Clicking is used instead of Enter to open chat: when a window with a default button is open
  (a login reward window, for one), Enter presses that button and the typed letters then act as
  hotkeys (open the character sheet, the datapad, walk). In mouse-look (a reticle, no pointer)
  a click reaches no window, so the script first taps PointerKey (Alt) for a pointer and taps it
  again afterwards to return to mouse-look. -Enter opens chat with Enter instead,
  for when the mouse is blocked: close open windows with {ESC} first.
  For /logout use swg-logout.ps1, which waits for the server's logout record.
  Never type a GM or admin command unless the task asks for it: it acts on the real server.
.EXAMPLE
  swg-say.ps1 "Hello from the test client"
.EXAMPLE
  swg-say.ps1 -Text "/tell SomeNpc hello" -Out tell.png
#>
param([Parameter(Mandatory, Position = 0)][string]$Text, [string]$ChatAt = '', [switch]$Enter,
  [double]$Wait = 2.0, [switch]$NoShot, [string]$Out = '')
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SwgClient.psm1') -Force -DisableNameChecking
$Out = Get-SwgShotPath $Out 'say.png'
if (-not $ChatAt) { $ChatAt = (Get-SwgConfig).ChatAt }
if ($Text -match '^\s*/logout\b') { 'Use swg-logout.ps1 for /logout: it waits for the server to record the logout.'; exit 1 }
$pointer = Open-SwgChat -ChatAt $ChatAt -Enter:$Enter
Send-SwgText $Text
Start-Sleep -Milliseconds 200
Send-SwgKeys '{ENTER}'
Start-Sleep -Milliseconds 300
if ($pointer) { Hide-SwgPointer }  # back to mouse-look, as it was
"sent: $Text"
Start-Sleep -Milliseconds ([int]($Wait * 1000))
if (-not $NoShot) { & (Join-Path $PSScriptRoot 'swg-shot.ps1') -Out $Out }
