<#
.SYNOPSIS
  Inventory installed apps + portable .exe files on Windows, to cross-reference
  against the Linux ecosystem when planning the Ubuntu migration.

.DESCRIPTION
  Reads the three Uninstall registry hives (HKLM, HKLM\WOW6432Node, HKCU), filters
  out OS/driver/runtime noise, then scans common portable-exe locations.

.OUTPUTS
  windows-inventory.json   (machine-readable)
  windows-inventory.md     (human-readable, with empty "Linux equivalent" column)
#>
[CmdletBinding()]
param(
  [string]$OutputDir = $PSScriptRoot
)

$ErrorActionPreference = 'Continue'

Write-Host "==> Enumerating installed apps from registry..." -ForegroundColor Cyan
$regPaths = @(
  'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
  'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
  'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$raw = foreach ($p in $regPaths) {
  Get-ItemProperty $p -ErrorAction SilentlyContinue
}

# Noise = OS components, runtimes, drivers, language packs, vendor bloat.
$noisePatterns = @(
  'Microsoft Visual C\+\+',
  'Microsoft \.NET',
  '\.NET Runtime', '\.NET SDK', '\.NET Host', '\.NET Framework',
  'Windows Software Development Kit',
  'Microsoft Edge Update', 'Microsoft Edge WebView2',
  'Update for ', 'Security Update', 'Hotfix',
  'Language Pack',
  'Realtek', 'Intel\(R\)', 'NVIDIA (Graphics|HD Audio|PhysX|FrameView)',
  'AMD Software', 'AMD Chipset',
  'Lenovo .* Driver', 'Lenovo Vantage Service',
  'MSI Development Tools'
)
$noiseRegex = '(?i)(' + ($noisePatterns -join '|') + ')'

$apps = $raw |
  Where-Object { $_.DisplayName -and ($_.DisplayName -notmatch $noiseRegex) } |
  ForEach-Object {
    [PSCustomObject]@{
      name        = $_.DisplayName
      version     = $_.DisplayVersion
      publisher   = $_.Publisher
      install_dir = $_.InstallLocation
    }
  } |
  Sort-Object name -Unique

Write-Host "    apps: $($apps.Count)"

Write-Host "==> Scanning for portable .exe files..." -ForegroundColor Cyan
$portableDirs = @(
  "$env:USERPROFILE\Desktop",
  "$env:USERPROFILE\Downloads",
  "$env:USERPROFILE\Documents",
  "$env:USERPROFILE\Tools",
  "$env:USERPROFILE\bin",
  "$env:USERPROFILE\portable",
  "$env:USERPROFILE\PortableApps",
  'C:\Tools',
  'C:\PortableApps',
  'C:\bin'
) | Where-Object { Test-Path $_ }

# Skip names that scream "installer/updater/patch", not portable app
$installerRegex = '(?i)(setup|install|installer|update|patch|redist|repair|uninstall)'

$portables = foreach ($d in $portableDirs) {
  Get-ChildItem -Path $d -Filter '*.exe' -Depth 2 -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -notmatch $installerRegex } |
    ForEach-Object {
      [PSCustomObject]@{
        name    = $_.BaseName
        path    = $_.FullName
        size_mb = [math]::Round($_.Length/1MB, 1)
      }
    }
}
Write-Host "    portable .exe candidates: $($portables.Count)"

# --- Output ---
$payload = [PSCustomObject]@{
  generated_at         = (Get-Date -Format 'yyyy-MM-ddTHH:mm:sszzz')
  host                 = $env:COMPUTERNAME
  user                 = $env:USERNAME
  installed_apps       = $apps
  portable_executables = $portables
}

$jsonOut = Join-Path $OutputDir 'windows-inventory.json'
$mdOut   = Join-Path $OutputDir 'windows-inventory.md'

$payload | ConvertTo-Json -Depth 5 | Out-File -FilePath $jsonOut -Encoding utf8

# Markdown view
$lines = New-Object System.Collections.Generic.List[string]
[void]$lines.Add('# Windows inventory')
[void]$lines.Add('')
[void]$lines.Add("Generated: $($payload.generated_at) on host **$($payload.host)** (user ``$($payload.user)``)")
[void]$lines.Add('')
[void]$lines.Add("## Installed apps ($($apps.Count))")
[void]$lines.Add('')
[void]$lines.Add('| Name | Version | Publisher | Linux equivalent |')
[void]$lines.Add('|---|---|---|---|')
foreach ($a in $apps) {
  $n = (($a.name      -as [string]) -replace '\|','\|')
  $v = (($a.version   -as [string]) -replace '\|','\|')
  $p = (($a.publisher -as [string]) -replace '\|','\|')
  [void]$lines.Add("| $n | $v | $p | |")
}
[void]$lines.Add('')
[void]$lines.Add("## Portable executables ($($portables.Count))")
[void]$lines.Add('')
[void]$lines.Add('| Name | Path | Size (MB) | Linux equivalent |')
[void]$lines.Add('|---|---|---|---|')
foreach ($pe in $portables) {
  $n  = ($pe.name -as [string]) -replace '\|','\|'
  $pa = ($pe.path -as [string]) -replace '\|','\|'
  [void]$lines.Add("| $n | $pa | $($pe.size_mb) | |")
}
$lines -join "`n" | Out-File -FilePath $mdOut -Encoding utf8

Write-Host ''
Write-Host 'Wrote:' -ForegroundColor Green
Write-Host "  $jsonOut"
Write-Host "  $mdOut"
