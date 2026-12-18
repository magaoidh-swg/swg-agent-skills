# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Prepare a picture (a game shot or a web page shot) for an issue: blur boxes, crop, cut rows off
  the top, scale to a width, and write PNG or JPEG (by the -Out extension).
.DESCRIPTION
  -Blur boxes ("x,y,w,h", several allowed) and -Region are in the INPUT picture's pixels; blur
  applies first, then the crop. Blur pixelates in blocks so the text under it cannot be read
  back. Use it to hide a real player's name, an account name, a host name or an address before an
  image goes anywhere public. Open the output again and look at it.
  JPEG at quality 84 and 1280 wide keeps a game shot near 200 KB; keep PNG for text-heavy pages.
.PARAMETER In       The picture to read.
.PARAMETER Out      The picture to write; .jpg or .jpeg writes JPEG, anything else PNG.
.PARAMETER Blur     Boxes to pixelate, "x,y,w,h", one or more.
.PARAMETER Region   The box to keep, "x,y,w,h"; applied after the blur.
.PARAMETER Top      Rows to cut off the top (a browser bar), when no -Region is given.
.PARAMETER Width    Scale down to this width (never up).
.PARAMETER Quality  JPEG quality, 1 to 100 (default 84).
.EXAMPLE
  redact-image.ps1 -In start.png -Out start.jpg -Width 1280 -Quality 84
.EXAMPLE
  redact-image.ps1 -In page.png -Out page-safe.png -Blur "40,10,300,24","900,10,200,24"
#>
param([Parameter(Mandatory)][string]$In, [Parameter(Mandatory)][string]$Out, [string[]]$Blur = @(),
  [string]$Region = '', [int]$Top = 0, [int]$Width = 0, [ValidateRange(1, 100)][int]$Quality = 84)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function ConvertTo-Box([string]$Text) {
  $n = @($Text -split '[,\s]+' | Where-Object { $_ -ne '' } | ForEach-Object { [int]$_ })
  if ($n.Count -ne 4) { throw "A box is 'x,y,w,h'; got '$Text'" }
  New-Object System.Drawing.Rectangle $n[0], $n[1], $n[2], $n[3]
}

$src = [System.Drawing.Image]::FromFile((Resolve-Path -LiteralPath $In).Path)
$bmp = New-Object System.Drawing.Bitmap $src
$src.Dispose()
$full = New-Object System.Drawing.Rectangle 0, 0, $bmp.Width, $bmp.Height

# powershell -File passes "a,b,c,d","e,f,g,h" as one string: take the numbers four at a time.
$boxes = @(foreach ($s in $Blur) {
    $n = @("$s" -split '[^\d-]+' | Where-Object { $_ -ne '' })
    if ($n.Count % 4) { throw "Blur boxes are 'x,y,w,h'; got '$s'" }
    for ($i = 0; $i -lt $n.Count; $i += 4) { $n[$i..($i + 3)] -join ',' }
  })
foreach ($b in $boxes) {
  $r = ConvertTo-Box $b
  $r.Intersect($full)
  if ($r.Width -le 0 -or $r.Height -le 0) { "blur box $b is outside the picture; skipped"; continue }
  $block = [Math]::Max(12, [int]([Math]::Min($r.Width, $r.Height) / 4))
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  for ($by = $r.Top; $by -lt $r.Bottom; $by += $block) {
    for ($bx = $r.Left; $bx -lt $r.Right; $bx += $block) {
      $c = $bmp.GetPixel([Math]::Min($bx + [int]($block / 2), $r.Right - 1), [Math]::Min($by + [int]($block / 2), $r.Bottom - 1))
      $brush = New-Object System.Drawing.SolidBrush $c
      $g.FillRectangle($brush, $bx, $by, [Math]::Min($block, $r.Right - $bx), [Math]::Min($block, $r.Bottom - $by))
      $brush.Dispose()
    }
  }
  $g.Dispose()
}

if ($Top -gt 0 -and -not $Region) { $Region = "0,$Top,$($bmp.Width),$($bmp.Height - $Top)" }
if ($Region) {
  $r = ConvertTo-Box $Region
  $r.Intersect($full)
  if ($r.Width -le 0 -or $r.Height -le 0) { throw "Region $Region is outside the $($bmp.Width) x $($bmp.Height) picture" }
  $c = $bmp.Clone($r, $bmp.PixelFormat); $bmp.Dispose(); $bmp = $c
}
if ($Width -gt 0 -and $Width -lt $bmp.Width) {
  $h = [Math]::Max(1, [int]($bmp.Height * $Width / $bmp.Width))
  $s = New-Object System.Drawing.Bitmap $Width, $h
  $g = [System.Drawing.Graphics]::FromImage($s)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.DrawImage($bmp, 0, 0, $Width, $h)
  $g.Dispose(); $bmp.Dispose(); $bmp = $s
}

$dir = Split-Path -Parent $Out
if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
if ($Out -match '\.jpe?g$') {
  $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
  $params = New-Object System.Drawing.Imaging.EncoderParameters 1
  $params.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), ([long]$Quality)
  $bmp.Save($Out, $codec, $params)
} else { $bmp.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png) }
"{0} ({1} x {2}, {3} KB, {4} box(es) blurred)" -f $Out, $bmp.Width, $bmp.Height, [int]((Get-Item -LiteralPath $Out).Length / 1024), $boxes.Count
$bmp.Dispose()
