# SPDX-License-Identifier: MIT
<#
  Shared functions for the swg-*.ps1 scripts beside this file: find the game window, give it
  focus, send keyboard and mouse input, capture it to an image, and read the SERVER's own record
  of a character entering or leaving the world. Nothing here sends input on import.

  Settings come from a PowerShell data file (see swg-client.example.psd1), found in this order:
    1. the path in the environment variable SWG_CLIENT_CONFIG
    2. %APPDATA%\swg-client\swg-client.psd1
  Keep that file outside any repository: it names your server's host and your test character.
#>

Set-StrictMode -Version 2

$script:Native = @"
using System;
using System.Runtime.InteropServices;
public static class SwgNative {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr pid);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool attach);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SetActiveWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr SetFocus(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, int d, UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr e);
  [DllImport("user32.dll")] public static extern short VkKeyScan(char c);
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint code, uint type);
  [StructLayout(LayoutKind.Sequential)] public struct CURSORINFO { public int cbSize; public int flags; public IntPtr hCursor; public POINT pt; }
  [DllImport("user32.dll")] public static extern bool GetCursorInfo(ref CURSORINFO ci);
  // False while the game hides the pointer (mouse-look: a reticle instead, clicks reach no window).
  public static bool CursorShowing() { CURSORINFO ci = new CURSORINFO(); ci.cbSize = Marshal.SizeOf(typeof(CURSORINFO)); return GetCursorInfo(ref ci) && (ci.flags & 1) != 0; }
  // The game reads the keyboard through DirectInput, which reads scan codes: every key carries one.
  public static void KeyDown(byte vk) { keybd_event(vk, (byte)MapVirtualKey(vk, 0), 0, UIntPtr.Zero); }
  public static void KeyUp(byte vk) { keybd_event(vk, (byte)MapVirtualKey(vk, 0), 2, UIntPtr.Zero); }
  public static void Key(byte vk) { KeyDown(vk); System.Threading.Thread.Sleep(40); KeyUp(vk); System.Threading.Thread.Sleep(40); }
  public static void Char(char c) {
    short v = VkKeyScan(c); byte vk = (byte)(v & 0xff); bool shift = (v & 0x100) != 0;
    if (shift) KeyDown(0x10);
    Key(vk);
    if (shift) KeyUp(0x10);
  }
}
"@
if (-not ('SwgNative' -as [type])) { Add-Type -TypeDefinition $script:Native }
[void][SwgNative]::SetProcessDPIAware()
Add-Type -AssemblyName System.Drawing, System.Windows.Forms

# ---- settings ----------------------------------------------------------------------------

function Get-SwgConfigPath {
  if ($env:SWG_CLIENT_CONFIG) { return $env:SWG_CLIENT_CONFIG }
  Join-Path $env:APPDATA 'swg-client\swg-client.psd1'
}

function Get-SwgConfig {
  $path = Get-SwgConfigPath
  if (-not (Test-Path -LiteralPath $path)) {
    throw "No settings file at $path. Copy swg-client.example.psd1 there (or set SWG_CLIENT_CONFIG) and fill it in."
  }
  $c = Import-PowerShellDataFile -LiteralPath $path
  $get = { param($k, $d) if ($c.ContainsKey($k) -and $null -ne $c[$k] -and "$($c[$k])" -ne '') { $c[$k] } else { $d } }
  $dir = & $get 'ClientDir' $null
  if (-not $dir) { throw "ClientDir is not set in $path." }
  $exe = & $get 'Exe' 'SwgClient_r.exe'
  $char = & $get 'Character' $null
  $loginCfg = & $get 'AutoLoginCfg' ''
  if (-not $char -and $loginCfg) {
    $f = Join-Path $dir $loginCfg
    if (Test-Path -LiteralPath $f) {
      $m = Select-String -LiteralPath $f -Pattern '^\s*avatarName\s*=\s*"?([^"]+)"?\s*$' | Select-Object -Last 1
      if ($m) { $char = $m.Matches[0].Groups[1].Value.Trim() }
    }
  }
  $record = & $get 'Record' @{}
  [pscustomobject]@{
    Path         = $path
    ClientDir    = $dir
    Exe          = Join-Path $dir $exe
    Process      = [IO.Path]::GetFileNameWithoutExtension($exe)
    WindowTitle  = & $get 'WindowTitle' ''
    CrashReports = & $get 'CrashReports' "$exe-*.txt"
    Character    = $char
    FirstName    = if ($char) { ($char -split '\s+')[0] } else { $null }
    ShotsDir     = & $get 'ShotsDir' (Join-Path ([IO.Path]::GetTempPath()) 'swg-client-shots')
    ChatAt       = & $get 'ChatAt' '260,667'
    ZoomOut      = [int](& $get 'ZoomOut' 12)
    PointerKey   = [int](& $get 'PointerKey' 0x12)
    Record       = $record
  }
}

function Get-SwgShotPath {
  param([string]$Out, [string]$Default)
  if ($Out) { return $Out }
  Join-Path (Get-SwgConfig).ShotsDir $Default
}

# ---- the client process and its window ----------------------------------------------------

function Get-SwgProcess {
  $cfg = Get-SwgConfig
  $all = @(Get-Process -Name $cfg.Process -ErrorAction SilentlyContinue)
  if ($cfg.WindowTitle) { $all = @($all | Where-Object { $_.MainWindowTitle -match $cfg.WindowTitle }) }
  $all | Select-Object -First 1
}

function Get-SwgConsoleSession {
  <# The client draws only in a desktop session that has a graphics adapter: the console, or a
     remote-desktop session while its viewer is connected. A disconnected remote-desktop session
     has none. Returns this process's session; Attached is $null when `query session` is missing
     (Windows Home) or prints a language this does not read. #>
  $me = (Get-Process -Id $PID).SessionId
  $rows = @()
  try { $rows = @(query session 2>$null) } catch { $rows = @() }
  foreach ($r in $rows) {
    $t = ($r -replace '^>', ' ').Trim() -split '\s+'
    foreach ($i in 0..($t.Count - 1)) {
      if ($t[$i] -eq "$me") {
        $name = if ($i -ge 2) { $t[0] } else { '' }
        $state = if ($i + 1 -lt $t.Count) { $t[$i + 1] } else { '' }
        $attached = if ($state -eq 'Active') { $true } elseif ($state -in 'Disc', 'Disconnected') { $false } else { $null }
        return [pscustomobject]@{ Id = $me; Name = $name; State = $state; Attached = $attached; Remote = ($name -like 'rdp-*') }
      }
    }
  }
  [pscustomobject]@{ Id = $me; Name = '?'; State = '?'; Attached = $null; Remote = $false }
}

function Get-SwgWindowRect {
  # The game's client area (the picture, no title bar) in screen pixels.
  param($Process = (Get-SwgProcess))
  if (-not $Process -or $Process.MainWindowHandle -eq [IntPtr]::Zero) { return $null }
  $h = $Process.MainWindowHandle
  $r = New-Object SwgNative+RECT
  [void][SwgNative]::GetClientRect($h, [ref]$r)
  $p = New-Object SwgNative+POINT
  [void][SwgNative]::ClientToScreen($h, [ref]$p)
  [pscustomobject]@{ X = $p.X; Y = $p.Y; W = $r.Right - $r.Left; H = $r.Bottom - $r.Top }
}

function Set-SwgForeground {
  $p = Get-SwgProcess
  if (-not $p) { throw 'The client is not running.' }
  if ([SwgNative]::IsIconic($p.MainWindowHandle)) { [void][SwgNative]::ShowWindow($p.MainWindowHandle, 9) }
  $g = $p.MainWindowHandle
  for ($i = 0; $i -lt 5 -and [SwgNative]::GetForegroundWindow() -ne $g; $i++) {
    if ($i -eq 0) { [void][SwgNative]::SetForegroundWindow($g) }
    else {
      # Windows refuses SetForegroundWindow from a background process while another window holds
      # focus. Joining the input queues of that window's thread and the game's lifts the lock.
      # The other window is not answered, closed or sent any key.
      $fg = [SwgNative]::GetForegroundWindow()
      $me = [SwgNative]::GetCurrentThreadId()
      $ft = [SwgNative]::GetWindowThreadProcessId($fg, [IntPtr]::Zero)
      $gt = [SwgNative]::GetWindowThreadProcessId($g, [IntPtr]::Zero)
      [void][SwgNative]::AttachThreadInput($me, $ft, $true); [void][SwgNative]::AttachThreadInput($me, $gt, $true)
      [void][SwgNative]::BringWindowToTop($g); [void][SwgNative]::SetForegroundWindow($g)
      [void][SwgNative]::SetActiveWindow($g); [void][SwgNative]::SetFocus($g)
      [void][SwgNative]::AttachThreadInput($me, $ft, $false); [void][SwgNative]::AttachThreadInput($me, $gt, $false)
    }
    Start-Sleep -Milliseconds 400
  }
  $p
}

# ---- input --------------------------------------------------------------------------------

function Assert-SwgForeground {
  # Keys go to whatever window has focus. Refuse unless it is the game: a system dialog on top
  # would receive them, and Enter would press its button.
  $p = Get-SwgProcess
  $fg = [SwgNative]::GetForegroundWindow()
  if (-not $p -or $fg -ne $p.MainWindowHandle) {
    $who = Get-Process | Where-Object { $_.MainWindowHandle -eq $fg } | Select-Object -First 1
    throw "The game window does not have focus (the foreground window belongs to '$(if ($who) { $who.ProcessName } else { $fg })'). No keys were sent."
  }
}

function Send-SwgKeys {
  # Named keys, e.g. '{ENTER}', '{ESC}{ESC}'. Only while the game window has focus.
  param([string]$Keys)
  Assert-SwgForeground
  $map = @{ '{ENTER}' = 0x0D; '{ESC}' = 0x1B; '{TAB}' = 0x09; '{BACKSPACE}' = 0x08; '{SPACE}' = 0x20;
    '{UP}' = 0x26; '{DOWN}' = 0x28; '{LEFT}' = 0x25; '{RIGHT}' = 0x27; '{DELETE}' = 0x2E; '{HOME}' = 0x24; '{END}' = 0x23 }
  foreach ($k in ($Keys -split '(?<=\})(?=\{)')) {
    if (-not $map.ContainsKey($k)) { throw "Unknown key $k (known: $($map.Keys -join ' '))" }
    [SwgNative]::Key([byte]$map[$k])
  }
}

function Send-SwgText {
  param([string]$Text)
  Assert-SwgForeground
  foreach ($c in $Text.ToCharArray()) { [SwgNative]::Char($c) }
}

function Assert-SwgPointer {
  <# Mouse input goes to the window under the pointer, not to the focused one. Refuse when that
     is not the game: a Windows security prompt dims the whole screen with an overlay window
     (class Shell_SystemDim) that swallows every click and wheel turn. #>
  param([int]$X, [int]$Y)
  $p = Get-SwgProcess
  $pt = New-Object SwgNative+POINT; $pt.X = $X; $pt.Y = $Y
  $h = [SwgNative]::WindowFromPoint($pt)
  $owner = [uint32]0; [void][SwgNative]::GetWindowThreadProcessId($h, [ref]$owner)
  if (-not $p -or $owner -ne $p.Id) {
    $c = New-Object System.Text.StringBuilder 128; [void][SwgNative]::GetClassName($h, $c, 128)
    $name = (Get-Process -Id $owner -ErrorAction SilentlyContinue).ProcessName
    throw "Something covers the game window at $X,$Y ($name, window class $c). Mouse input would not reach the game; the keyboard still does. If it is a Windows prompt, leave it for the machine's owner: use keyboard-only steps (-Enter) or wait."
  }
}

function Send-SwgClick {
  # A click at a point of the game window (window pixels). The small move first lets the game
  # see the pointer arrive.
  param([Parameter(Mandatory)]$Process, [Parameter(Mandatory)][string]$At, [switch]$Right, [switch]$Double)
  $rect = Get-SwgWindowRect $Process
  $xy = $At -split ','
  $x = $rect.X + [int]$xy[0]; $y = $rect.Y + [int]$xy[1]
  Assert-SwgPointer $x $y
  [void][SwgNative]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 250
  [SwgNative]::mouse_event(0x0001, 1, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 150
  $down = if ($Right) { 0x0008 } else { 0x0002 }; $up = if ($Right) { 0x0010 } else { 0x0004 }
  $times = if ($Double) { 2 } else { 1 }
  for ($i = 0; $i -lt $times; $i++) {
    [SwgNative]::mouse_event($down, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 90
    [SwgNative]::mouse_event($up, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 120
  }
}

function Test-SwgPointerShowing {
  <# True when the game shows a mouse pointer: in pointer mode, or while one of its windows (a
     message box, a question) is open. Call it with the pointer over the game window. The cursor
     state read here is the one the window under the pointer last set, and the game sets it when
     the mouse moves: nudge the mouse there and back first. Read without the nudge, it can say
     "no pointer" while a game window is open, and a PointerKey tap then hides that window
     without answering it. #>
  [SwgNative]::mouse_event(0x0001, 1, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 150
  [SwgNative]::mouse_event(0x0001, -1, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 250
  [SwgNative]::CursorShowing()
}

function Show-SwgPointer {
  <# Make sure the game shows a mouse pointer, so a click reaches its interface. In mouse-look
     (the NGE client's default in the world) the game hides the pointer and a click at the chat
     box does nothing: the letters typed next act as hotkeys. Tapping PointerKey (Alt) toggles a
     pointer. Returns $true when it toggled one on (tap the key again to go back to mouse-look),
     $false when a pointer was already showing. Call it with the pointer over the game window. #>
  $vk = (Get-SwgConfig).PointerKey
  if (-not $vk -or (Test-SwgPointerShowing)) { return $false }
  Assert-SwgForeground
  [SwgNative]::Key([byte]$vk); Start-Sleep -Milliseconds 400
  if (-not [SwgNative]::CursorShowing()) {
    throw "The game shows no mouse pointer (mouse-look) and PointerKey $vk did not bring one. No keys were typed. Use -Enter, or set PointerKey in the settings."
  }
  $true
}

function Hide-SwgPointer {
  # Go back to mouse-look after Show-SwgPointer turned a pointer on.
  $vk = (Get-SwgConfig).PointerKey
  if (-not $vk -or -not [SwgNative]::CursorShowing()) { return }
  Assert-SwgForeground
  [SwgNative]::Key([byte]$vk); Start-Sleep -Milliseconds 300
}

function Open-SwgChat {
  <# Put the keyboard focus in the chat input. Default: click the input box (window pixels),
     after turning a pointer on if the game is in mouse-look. -Enter: press Enter instead (safe
     only when no window with a default button is open). Returns $true when it turned a pointer
     on, so the caller can turn it off again (Hide-SwgPointer) when done. #>
  param([string]$ChatAt = (Get-SwgConfig).ChatAt, [switch]$Enter)
  $p = Set-SwgForeground
  if ($Enter) { Send-SwgKeys '{ENTER}'; Start-Sleep -Milliseconds 300; return $false }
  $rect = Get-SwgWindowRect $p
  $xy = $ChatAt -split ','
  Assert-SwgPointer ($rect.X + [int]$xy[0]) ($rect.Y + [int]$xy[1])
  [void][SwgNative]::SetCursorPos($rect.X + [int]$xy[0], $rect.Y + [int]$xy[1]); Start-Sleep -Milliseconds 150
  $shown = Show-SwgPointer
  Send-SwgClick -Process $p -At $ChatAt
  Start-Sleep -Milliseconds 300
  $shown
}

# ---- pictures -----------------------------------------------------------------------------

function ConvertTo-SwgRect {
  param([string]$Text)
  $n = @($Text -split '[,\s]+' | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })
  if ($n.Count -ne 4) { throw "A box is 'x,y,w,h'; got '$Text'" }
  New-Object System.Drawing.Rectangle $n[0], $n[1], $n[2], $n[3]
}

function Edit-SwgBitmap {
  <# Blur boxes (pixelate them so text cannot be read back), then crop, then scale.
     Blur boxes are in the ORIGINAL picture's pixels, so measure them before cropping. #>
  param([System.Drawing.Bitmap]$Bitmap, [string]$Region = '', [string[]]$Blur = @(), [double]$Scale = 1.0)
  foreach ($b in $Blur) {
    if (-not $b) { continue }
    $r = ConvertTo-SwgRect $b
    $r.Intersect((New-Object System.Drawing.Rectangle 0, 0, $Bitmap.Width, $Bitmap.Height))
    if ($r.Width -le 0 -or $r.Height -le 0) { continue }
    $block = [Math]::Max(12, [int]([Math]::Min($r.Width, $r.Height) / 4))
    $g = [System.Drawing.Graphics]::FromImage($Bitmap)
    for ($by = $r.Top; $by -lt $r.Bottom; $by += $block) {
      for ($bx = $r.Left; $bx -lt $r.Right; $bx += $block) {
        $c = $Bitmap.GetPixel([Math]::Min($bx + [int]($block / 2), $r.Right - 1), [Math]::Min($by + [int]($block / 2), $r.Bottom - 1))
        $brush = New-Object System.Drawing.SolidBrush $c
        $g.FillRectangle($brush, $bx, $by, [Math]::Min($block, $r.Right - $bx), [Math]::Min($block, $r.Bottom - $by))
        $brush.Dispose()
      }
    }
    $g.Dispose()
  }
  if ($Region) {
    $r = ConvertTo-SwgRect $Region
    $r.Intersect((New-Object System.Drawing.Rectangle 0, 0, $Bitmap.Width, $Bitmap.Height))
    if ($r.Width -le 0 -or $r.Height -le 0) { throw "Region $Region is outside the $($Bitmap.Width) x $($Bitmap.Height) picture" }
    $c = $Bitmap.Clone($r, $Bitmap.PixelFormat)
    $Bitmap.Dispose(); $Bitmap = $c
  }
  if ($Scale -gt 0 -and $Scale -ne 1.0) {
    $w = [Math]::Max(1, [int]($Bitmap.Width * $Scale)); $h = [Math]::Max(1, [int]($Bitmap.Height * $Scale))
    $s = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($s)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawImage($Bitmap, 0, 0, $w, $h)
    $g.Dispose(); $Bitmap.Dispose(); $Bitmap = $s
  }
  $Bitmap
}

function Save-SwgImage {
  <# Capture a screen rectangle to PNG, with optional crop (Region) and blurred boxes (Blur),
     both in the captured picture's own pixels, then an optional downscale. #>
  param(
    [Parameter(Mandatory)][int]$X, [Parameter(Mandatory)][int]$Y,
    [Parameter(Mandatory)][int]$W, [Parameter(Mandatory)][int]$H,
    [Parameter(Mandatory)][string]$Out,
    [string]$Region = '', [string[]]$Blur = @(), [double]$Scale = 1.0
  )
  $bmp = New-Object System.Drawing.Bitmap $W, $H
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($X, $Y, 0, 0, (New-Object System.Drawing.Size $W, $H))
  $g.Dispose()
  $bmp = Edit-SwgBitmap -Bitmap $bmp -Region $Region -Blur $Blur -Scale $Scale
  $dir = Split-Path -Parent $Out
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
  $bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
  $res = "saved $Out ($($bmp.Width) x $($bmp.Height))"
  $bmp.Dispose()
  $res
}

# ---- the server's record of the character -------------------------------------------------
# Record settings (see swg-client.example.psd1):
#   Path    a file this machine can read, or
#   Tail    a command (array) that prints the last {lines} lines, or the current state when Poll
#   Follow  a command (array) that prints new lines as the server writes them (tail -F)
#   Login   regex for a line meaning "the character entered the world" ({first} {name} are filled in)
#   Logout  regex for a line meaning "the character left the world"
#   Poll    $true: Tail prints a snapshot (a who-is-online file); Login matching it = in the world

function Format-SwgRecordPattern {
  param([string]$Pattern)
  $cfg = Get-SwgConfig
  $Pattern.Replace('{first}', [regex]::Escape("$($cfg.FirstName)")).Replace('{name}', [regex]::Escape("$($cfg.Character)"))
}

function Get-SwgRecordValue {
  param([string]$Key)
  $r = (Get-SwgConfig).Record
  if ($r -and $r.ContainsKey($Key)) { $r[$Key] } else { $null }
}

function Test-SwgRecordConfigured {
  [bool](((Get-SwgRecordValue 'Path') -or (Get-SwgRecordValue 'Tail')) -and (Get-SwgRecordValue 'Login'))
}

function ConvertTo-SwgArgument {
  # Quote one argument for Start-Process, which joins its arguments with spaces.
  param([string]$Arg)
  if ($Arg -notmatch '[\s"]') { return $Arg }
  '"' + ($Arg -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

function Invoke-SwgCommand {
  # Run a configured command (an array: program, then arguments) and return its output lines.
  param([Parameter(Mandatory)][object[]]$Command, [int]$Lines = 2000)
  $c = @($Command | ForEach-Object { "$_".Replace('{lines}', "$Lines") })
  $ErrorActionPreference = 'Continue'  # stderr is not an error by itself; the exit code is
  $rest = if ($c.Count -gt 1) { $c[1..($c.Count - 1)] } else { @() }
  $out = & $c[0] @rest 2>&1
  if ($LASTEXITCODE -ne 0) { throw "$($c[0]) failed ($LASTEXITCODE): $($out | Select-Object -First 3)" }
  @($out | ForEach-Object { "$_" })
}

function Get-SwgRecordLines {
  param([int]$Lines = 2000)
  $r = (Get-SwgConfig).Record
  if ($r.ContainsKey('Path') -and $r.Path) { return @(Get-Content -LiteralPath $r.Path -Tail $Lines -ErrorAction Stop) }
  Invoke-SwgCommand -Command $r.Tail -Lines $Lines
}

function Get-SwgCharacterState {
  <# In the world according to the SERVER: the character's last login or logout line, or, with
     Poll, whether the snapshot lists the character. A server that writes nothing when a client
     is dropped keeps 'in-world' until a clean /logout. #>
  if (-not (Test-SwgRecordConfigured)) { return [pscustomobject]@{ State = 'not-configured'; Line = $null; Note = 'Record is not set in the settings file: nothing can confirm a login or a logout.' } }
  $r = (Get-SwgConfig).Record
  $login = Format-SwgRecordPattern $r.Login
  $lines = Get-SwgRecordLines
  $poll = $r.ContainsKey('Poll') -and $r.Poll
  if ($poll) {
    $hit = $lines | Where-Object { $_ -imatch $login } | Select-Object -Last 1
    return [pscustomobject]@{ State = $(if ($hit) { 'in-world' } else { 'logged-out' }); Line = $hit; Note = 'from a snapshot' }
  }
  $logout = if ($r.ContainsKey('Logout') -and $r.Logout) { Format-SwgRecordPattern $r.Logout } else { $null }
  $last = $null; $state = 'unknown'
  foreach ($l in $lines) {
    if ($l -imatch $login) { $last = $l; $state = 'in-world' }
    elseif ($logout -and $l -imatch $logout) { $last = $l; $state = 'logged-out' }
  }
  $note = if ($state -eq 'unknown') { 'no login or logout line for the character in the lines read' } else { '' }
  [pscustomobject]@{ State = $state; Line = $last; Note = $note }
}

function Start-SwgRecordWatch {
  <# Start watching for NEW lines. Read with Read-SwgRecordWatch, end with Stop-SwgRecordWatch. #>
  $r = (Get-SwgConfig).Record
  $poll = $r.ContainsKey('Poll') -and $r.Poll
  if ($poll) { return [pscustomobject]@{ Kind = 'poll'; Process = $null; Out = $null; Err = $null; Seen = 0 } }
  if ($r.ContainsKey('Path') -and $r.Path) {
    return [pscustomobject]@{ Kind = 'file'; Process = $null; Out = $r.Path; Err = $null; Seen = (Get-Item -LiteralPath $r.Path).Length }
  }
  if (-not ($r.ContainsKey('Follow') -and $r.Follow)) { throw 'Record.Follow is not set: nothing can follow the server record as it is written.' }
  $out = Join-Path ([IO.Path]::GetTempPath()) ("swg-record-{0}.log" -f [guid]::NewGuid().ToString('N').Substring(0, 8))
  $err = "$out.err"
  $c = @($r.Follow | ForEach-Object { "$_" })
  $argText = (@($c | Select-Object -Skip 1) | ForEach-Object { ConvertTo-SwgArgument $_ }) -join ' '
  $p = Start-Process -FilePath $c[0] -ArgumentList $argText -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
  Start-Sleep -Seconds 2
  if ($p.HasExited) { throw "Could not follow the server record: $(Get-Content -LiteralPath $err -ErrorAction SilentlyContinue | Select-Object -First 3)" }
  [pscustomobject]@{ Kind = 'follow'; Process = $p; Out = $out; Err = $err; Seen = 0 }
}

function Read-SwgRecordWatch {
  <# -For login|logout: the first new line that matches, or $null. With Poll, the snapshot is
     read again: 'login' matches when the character is listed, 'logout' when it is not. #>
  param([Parameter(Mandatory)]$Watch, [Parameter(Mandatory)][ValidateSet('login', 'logout')][string]$For)
  $r = (Get-SwgConfig).Record
  if ($Watch.Kind -eq 'poll') {
    $s = Get-SwgCharacterState
    if ($For -eq 'login' -and $s.State -eq 'in-world') { return $s.Line }
    if ($For -eq 'logout' -and $s.State -eq 'logged-out') { return 'not listed in the snapshot' }
    return $null
  }
  $pattern = if ($For -eq 'login') { $r.Login } elseif ($r.ContainsKey('Logout')) { $r.Logout } else { $null }
  if (-not $pattern) { throw "Record.$((Get-Culture).TextInfo.ToTitleCase($For)) is not set." }
  $pattern = Format-SwgRecordPattern $pattern
  $new = @()
  if ($Watch.Kind -eq 'file') {
    $fs = [IO.File]::Open($Watch.Out, 'Open', 'Read', 'ReadWrite')
    try {
      if ($fs.Length -lt $Watch.Seen) { $Watch.Seen = 0 }  # the file was replaced
      [void]$fs.Seek($Watch.Seen, 'Begin')
      $text = (New-Object IO.StreamReader $fs).ReadToEnd()
      $Watch.Seen = $fs.Length
    } finally { $fs.Dispose() }
    $new = $text -split "`r?`n"
  } else {
    if (-not (Test-Path -LiteralPath $Watch.Out)) { return $null }
    $lines = @(Get-Content -LiteralPath $Watch.Out -ErrorAction SilentlyContinue)
    if ($lines.Count -gt $Watch.Seen) { $new = $lines[$Watch.Seen..($lines.Count - 1)]; $Watch.Seen = $lines.Count }
  }
  $new | Where-Object { $_ -imatch $pattern } | Select-Object -First 1
}

function Stop-SwgRecordWatch {
  param($Watch)
  if (-not $Watch -or $Watch.Kind -ne 'follow') { return }
  if ($Watch.Process -and -not $Watch.Process.HasExited) { Stop-Process -Id $Watch.Process.Id -Force -ErrorAction SilentlyContinue }
  Remove-Item -LiteralPath $Watch.Out, $Watch.Err -ErrorAction SilentlyContinue
}

# ---- odds and ends ------------------------------------------------------------------------

function Get-SwgCrashLines {
  # The first useful lines of the newest crash report the client wrote beside itself.
  param([datetime]$Since = [datetime]::MinValue, [int]$First = 12)
  $cfg = Get-SwgConfig
  $f = Get-ChildItem -LiteralPath $cfg.ClientDir -Filter $cfg.CrashReports -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -ge $Since } | Sort-Object LastWriteTime | Select-Object -Last 1
  if (-not $f) { return @() }
  @("crash report: $($f.FullName)") + @(Get-Content -LiteralPath $f.FullName |
    Where-Object { $_ -match 'FATAL|Exception|ERROR|Appearance file|Scene|Player|Cluster' } | Select-Object -First $First)
}

function Stop-SwgKeepalive {
  # A keepalive nudges the mouse, and a mouse move cancels /logout. Stop them first.
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'swg-keepalive\.ps1' -and $_.ProcessId -ne $PID } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; "stopped keepalive pid $($_.ProcessId)" }
}

Export-ModuleMember -Function *
