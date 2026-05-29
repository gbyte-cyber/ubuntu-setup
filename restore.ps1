<#
.SYNOPSIS
  Restores pair-coder onto a fresh Windows machine from the bundle in this folder.

.DESCRIPTION
  Idempotent. Safe to re-run; existing items are preserved unless -Force is passed.
  Performs: prereq check -> git clone+checkout -> extract project-state.zip ->
  extract claude-state.zip -> rename Claude project-state slug for the new path ->
  create venv -> pip install -> pytest smoke test.

.PARAMETER TargetPath
  Where the project should live. Defaults to <Documents>\jgonzalez\pair-coder.

.PARAMETER Force
  Overwrite the target directory's gitignored items if they already exist.

.EXAMPLE
  .\restore.ps1
  .\restore.ps1 -TargetPath 'D:\code\pair-coder'
#>
[CmdletBinding()]
param(
  [string]$TargetPath = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'jgonzalez\pair-coder'),
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$BundleDir = $PSScriptRoot
$RepoUrl   = 'https://github.com/gbyte-cyber/pair-coder.git'
$Branch    = 'feature/docs-polish'
$OldSlug   = 'c--Users-Lenovo-Documents-jgonzalez-pair-coder'

function Write-Step($msg)  { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)    { Write-Host "    OK  $msg" -ForegroundColor Green }
function Write-Warn2($msg) { Write-Host "    !!  $msg" -ForegroundColor Yellow }

# ---------------------------------------------------------------- 1. Prereqs
Write-Step 'Checking prerequisites'
foreach ($cmd in 'git','python') {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
    throw "Missing required command: $cmd. Install it and re-run."
  }
}
$pyVer = (& python --version) -replace '^Python ',''
Write-Ok "git: $(git --version)"
Write-Ok "python: $pyVer"
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  Write-Warn2 'claude CLI not on PATH. Claude Code state will still be restored, but you must install Claude Code separately.'
}

foreach ($zip in 'project-state.zip','claude-state.zip') {
  if (-not (Test-Path (Join-Path $BundleDir $zip))) {
    throw "Bundle file missing: $zip (looked in $BundleDir)"
  }
}
Write-Ok "Bundles present in $BundleDir"

# ---------------------------------------------------------------- 2. Clone
Write-Step "Cloning repo to $TargetPath"
if (Test-Path (Join-Path $TargetPath '.git')) {
  Write-Ok 'Repo already exists; fetching latest'
  git -C $TargetPath fetch --all --prune
} else {
  $parent = Split-Path $TargetPath -Parent
  if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
  git clone $RepoUrl $TargetPath
}
git -C $TargetPath checkout $Branch
Write-Ok "On branch $Branch at $(git -C $TargetPath rev-parse --short HEAD)"

# ---------------------------------------------------------------- 3. Project state
Write-Step 'Extracting project-state.zip over project root'
$projectZip = Join-Path $BundleDir 'project-state.zip'
if ($Force) {
  Expand-Archive -Path $projectZip -DestinationPath $TargetPath -Force
} else {
  # Manual extract that skips files which already exist
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $archive = [System.IO.Compression.ZipFile]::OpenRead($projectZip)
  try {
    foreach ($entry in $archive.Entries) {
      $dest = Join-Path $TargetPath $entry.FullName
      if ($entry.FullName.EndsWith('/')) {
        if (-not (Test-Path $dest)) { New-Item -ItemType Directory -Path $dest -Force | Out-Null }
        continue
      }
      if (Test-Path $dest) { continue }
      $destDir = Split-Path $dest -Parent
      if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
      [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $false)
    }
  } finally { $archive.Dispose() }
}
Write-Ok '.env, .claude/settings.local.json, docs/, logs/, state/, workspace/ restored'

# ---------------------------------------------------------------- 4. Claude state
Write-Step "Extracting claude-state.zip into $env:USERPROFILE\.claude"
$ClaudeHome = Join-Path $env:USERPROFILE '.claude'
if (-not (Test-Path $ClaudeHome)) { New-Item -ItemType Directory -Path $ClaudeHome -Force | Out-Null }
$claudeZip = Join-Path $BundleDir 'claude-state.zip'
if ($Force) {
  Expand-Archive -Path $claudeZip -DestinationPath $ClaudeHome -Force
} else {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $archive = [System.IO.Compression.ZipFile]::OpenRead($claudeZip)
  try {
    foreach ($entry in $archive.Entries) {
      $dest = Join-Path $ClaudeHome $entry.FullName
      if ($entry.FullName.EndsWith('/')) {
        if (-not (Test-Path $dest)) { New-Item -ItemType Directory -Path $dest -Force | Out-Null }
        continue
      }
      if (Test-Path $dest) { continue }
      $destDir = Split-Path $dest -Parent
      if (-not (Test-Path $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
      [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $false)
    }
  } finally { $archive.Dispose() }
}
Write-Ok "$ClaudeHome populated"

# ---------------------------------------------------------------- 5. Rename slug
Write-Step 'Renaming Claude project-state directory to match new path'
# Convention: replace ':' and any '\' or '/' in the absolute path with '-',
# and lowercase only the drive letter. Example:
#   C:\Users\Lenovo\Documents\jgonzalez\pair-coder
#     -> c--Users-Lenovo-Documents-jgonzalez-pair-coder
$absTarget = (Resolve-Path $TargetPath).Path
$drive     = $absTarget.Substring(0,1).ToLower()
$rest      = $absTarget.Substring(1)
$NewSlug   = ($drive + $rest) -replace ':','-' -replace '[\\/]','-'

$projectsDir = Join-Path $ClaudeHome 'projects'
$oldSlugDir  = Join-Path $projectsDir $OldSlug
$newSlugDir  = Join-Path $projectsDir $NewSlug

if ($OldSlug -ieq $NewSlug) {
  Write-Ok "Path unchanged from old laptop; slug already correct ($NewSlug)"
} elseif (-not (Test-Path $oldSlugDir)) {
  Write-Warn2 "Old slug dir not found at $oldSlugDir (already renamed?). Skipping."
} elseif (Test-Path $newSlugDir) {
  Write-Warn2 "Target slug dir already exists at $newSlugDir."
  Write-Warn2 "Merging contents from old -> new (existing files in new are kept)."
  Get-ChildItem -LiteralPath $oldSlugDir -Force | ForEach-Object {
    $dst = Join-Path $newSlugDir $_.Name
    if (-not (Test-Path $dst)) { Move-Item -LiteralPath $_.FullName -Destination $dst }
  }
  if (-not (Get-ChildItem -LiteralPath $oldSlugDir -Force)) { Remove-Item $oldSlugDir -Force }
} else {
  Rename-Item -LiteralPath $oldSlugDir -NewName $NewSlug
  Write-Ok "Renamed -> $NewSlug"
}

# ---------------------------------------------------------------- 6. Venv + deps
Write-Step 'Creating venv and installing requirements'
Push-Location $TargetPath
try {
  if (-not (Test-Path '.venv')) { python -m venv .venv }
  & .\.venv\Scripts\python.exe -m pip install --upgrade pip --quiet
  & .\.venv\Scripts\python.exe -m pip install -r requirements.txt --quiet
  Write-Ok 'Dependencies installed'

  # ---------------------------------------------------------- 7. Smoke test
  Write-Step 'Running pytest smoke test'
  & .\.venv\Scripts\python.exe -m pytest -q
  if ($LASTEXITCODE -ne 0) {
    Write-Warn2 "pytest exited with code $LASTEXITCODE. Inspect above output."
  } else {
    Write-Ok 'pytest passed'
  }
} finally { Pop-Location }

Write-Host ''
Write-Host '=================================================================' -ForegroundColor Green
Write-Host ' Restore complete.' -ForegroundColor Green
Write-Host "   Project: $TargetPath"
Write-Host "   Claude slug: $NewSlug"
Write-Host ''
Write-Host ' Next steps:'
Write-Host "   1. cd `"$TargetPath`""
Write-Host '   2. Open in VS Code, start Claude Code, ask it what it remembers.'
Write-Host '   3. Delete this pair-coder-migration folder once verified (contains secrets).'
Write-Host '================================================================='
