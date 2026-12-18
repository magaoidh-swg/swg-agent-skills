# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
  Put evidence images where a GitHub issue comment can show them: commit them to the orphan
  branch `evidence` of the issue's own repository under <issue number>/, and print the Markdown
  to paste into the comment.
.DESCRIPTION
  GitHub has no API to upload an image into an issue comment (the web editor's upload is not a
  public API). So the images go into the same repository, on a branch that shares no history
  with the code and is never merged:
    public repository   ![name](https://raw.githubusercontent.com/<repo>/evidence/<n>/<file>)
    private repository  ![name](https://github.com/<repo>/blob/evidence/<n>/<file>?raw=true)
                        plus a blob link; the image shows only to people who can read the repo.
  The branch is created on first use (one README commit, no parent). Uses `gh api` as the
  signed-in account; nothing is cloned or checked out.

  PUBLIC repositories: the image is world-readable for good, in git history, even if the
  comment is deleted later. Look at every image first: no real player's name, no account name,
  no host name or address, no key. Crop or blur (redact-image.ps1). Then, and only then, pass
  -Reviewed. Without it the script refuses a public repository.
.PARAMETER Repo      owner/name. Always explicit: in a fork, gh's default can be the upstream.
.PARAMETER Issue     The issue (or pull request) number the images belong to.
.PARAMETER Path      One or more image files (png, jpg, gif, webp; under 20 MB each).
.PARAMETER Reviewed  Required for a public repository: you looked at each image and it is safe.
.PARAMETER Force     Replace a file of the same name already under <issue>/.
.PARAMETER Branch    The orphan branch the images go to (default evidence).
.EXAMPLE
  publish-evidence.ps1 -Repo your-org/your-private-repo -Issue 12 -Path start.png
.EXAMPLE
  publish-evidence.ps1 -Repo your-org/your-server -Issue 140 -Path a.jpg -Reviewed
#>
param(
  [Parameter(Mandatory)][ValidatePattern('^[\w.-]+/[\w.-]+$')][string]$Repo,
  [Parameter(Mandatory)][ValidateRange(1, 999999)][int]$Issue,
  [Parameter(Mandatory)][string[]]$Path,
  [switch]$Reviewed,
  [switch]$Force,
  [string]$Branch = 'evidence'
)
$ErrorActionPreference = 'Stop'

function Invoke-Gh {
  param([string[]]$GhArgs, [string]$Json)
  $ErrorActionPreference = 'Continue'  # gh's stderr (a 404) is data here; the exit code decides
  $tmp = $null
  if ($Json) { $tmp = [IO.Path]::GetTempFileName(); [IO.File]::WriteAllText($tmp, $Json, (New-Object Text.UTF8Encoding $false)); $GhArgs += @('--input', $tmp) }
  try {
    $out = & gh @GhArgs 2>&1
    $code = $LASTEXITCODE
  } finally { if ($tmp) { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue } }
  [pscustomobject]@{ Code = $code; Out = ($out | Out-String) }
}

# powershell -File passes "a.jpg,b.jpg" as one string: split it.
$Path = @($Path | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().Trim('"', "'") } | Where-Object { $_ })
$files = foreach ($p in $Path) {
  $f = Get-Item -LiteralPath $p
  if ($f.Extension -notmatch '^\.(png|jpe?g|gif|webp)$') { throw "$($f.Name): not an image (png, jpg, gif, webp)" }
  if ($f.Length -gt 20MB) { throw "$($f.Name): $([int]($f.Length / 1MB)) MB; shrink it (redact-image.ps1 -Width 1280 -Out x.jpg)" }
  $f
}

$vis = Invoke-Gh @('repo', 'view', $Repo, '--json', 'visibility', '-q', '.visibility')
if ($vis.Code -ne 0) { throw "gh repo view $Repo failed: $($vis.Out)" }
$visibility = $vis.Out.Trim()
if ($visibility -eq 'PUBLIC' -and -not $Reviewed) {
  "REFUSED: $Repo is PUBLIC. Look at each image first: no real player's name, no account name,"
  'no host name or address, no key. Crop or blur with redact-image.ps1, then rerun with -Reviewed.'
  exit 1
}

# The branch, created as an orphan on first use.
$b = Invoke-Gh @('api', "repos/$Repo/branches/$Branch")
if ($b.Code -ne 0) {
  if ($b.Out -notmatch 'Not Found|404') { throw "checking branch ${Branch}: $($b.Out)" }
  $readme = "# Evidence`n`nImages attached to issue comments, one folder per issue or pull request number.`n" +
    "This branch shares no history with the code and is never merged.`n"
  $tree = Invoke-Gh @('api', '-X', 'POST', "repos/$Repo/git/trees", '-q', '.sha') (@{ tree = @(@{ path = 'README.md'; mode = '100644'; type = 'blob'; content = $readme }) } | ConvertTo-Json -Depth 5)
  if ($tree.Code -ne 0) { throw "creating tree: $($tree.Out)" }
  $commit = Invoke-Gh @('api', '-X', 'POST', "repos/$Repo/git/commits", '-q', '.sha') (@{ message = 'Evidence branch: images for issue comments'; tree = $tree.Out.Trim(); parents = @() } | ConvertTo-Json)
  if ($commit.Code -ne 0) { throw "creating commit: $($commit.Out)" }
  $ref = Invoke-Gh @('api', '-X', 'POST', "repos/$Repo/git/refs") (@{ ref = "refs/heads/$Branch"; sha = $commit.Out.Trim() } | ConvertTo-Json)
  if ($ref.Code -ne 0) { throw "creating branch: $($ref.Out)" }
  "created orphan branch $Branch in $Repo"
}

$md = @()
foreach ($f in $files) {
  $name = ($f.Name -replace '[^A-Za-z0-9._-]', '-')
  $rel = "$Issue/$name"
  $existing = Invoke-Gh @('api', "repos/$Repo/contents/${rel}?ref=$Branch", '-q', '.sha')
  $body = @{ message = "Evidence for #${Issue}: $name"; branch = $Branch; content = [Convert]::ToBase64String([IO.File]::ReadAllBytes($f.FullName)) }
  if ($existing.Code -eq 0) {
    if (-not $Force) { throw "$rel already exists on $Branch; rename the file or pass -Force to replace it" }
    $body.sha = $existing.Out.Trim()
  }
  $put = Invoke-Gh @('api', '-X', 'PUT', "repos/$Repo/contents/$rel", '-q', '.commit.sha') ($body | ConvertTo-Json)
  if ($put.Code -ne 0) { throw "uploading ${rel}: $($put.Out)" }
  $alt = [IO.Path]::GetFileNameWithoutExtension($name)
  if ($visibility -eq 'PUBLIC') {
    $md += "![$alt](https://raw.githubusercontent.com/$Repo/$Branch/$rel)"
  } else {
    $md += "![$alt](https://github.com/$Repo/blob/$Branch/${rel}?raw=true)"
    $md += "([$name](https://github.com/$Repo/blob/$Branch/$rel))"
  }
  "uploaded $rel ($([int]($f.Length / 1KB)) KB) in commit $($put.Out.Trim().Substring(0, 7))"
}
''
"Markdown for the comment ($visibility repository):"
$md
