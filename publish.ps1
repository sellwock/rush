<#
  Rush — publish a new version.

  Usage (from PowerShell, in this 'site' folder):
    .\publish.ps1 -Version 1.2.0 -Notes "Line one","Line two" -SiteUrl "https://YOUR-USER.github.io/rush" -ExeUrl "https://github.com/YOUR-USER/rush/releases/download/v1.2.0/Rush.exe"

  -SiteUrl  : where this site is hosted (GitHub Pages base URL, no trailing slash).
  -ExeUrl   : direct link to the exe that installed apps download. For GitHub this should be a
              Release asset URL (GitHub rejects >100 MB files in the git tree).
              If omitted, defaults to "$SiteUrl/Rush.exe".

  What it does:
    1. Bumps <Version> in src\RushLauncher.csproj
    2. Publishes the single-file Rush.exe into ..\dist
    3. Copies it here as Rush.exe (for manual upload / release asset)
    4. Writes latest.json (version, exe url, notes, sha256)
    5. Updates the app's default manifest URL (src\Wpf\Services\UpdateService.cs)
#>
param(
  [Parameter(Mandatory = $true)][string]$Version,
  [string]$Notes = "",
  [string]$NotesFile = "",
  [string]$SiteUrl = "",
  [string]$ExeUrl = ""
)

# Notes can come as:
#  - NotesFile: path to a JSON array of strings or a text file (one note per line)
#  - Notes: a path to a .json/.txt file, or newline- or ';' separated text, or one note
$notesList = @()
$notesSource = if ($NotesFile) { $NotesFile } elseif ($Notes -and (Test-Path -LiteralPath $Notes)) { $Notes } else { "" }
if ($notesSource) {
  $raw = Get-Content -LiteralPath $notesSource -Raw -Encoding UTF8
  if ($notesSource -match '\.json$') {
    $parsed = $raw | ConvertFrom-Json
    $notesList = @($parsed | ForEach-Object { [string]$_ } | Where-Object { $_ })
  } else {
    $notesList = @($raw -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
  }
} elseif ($Notes) {
  $notesList = @($Notes -split "(`r?`n|;)" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}
if ($notesList.Count -eq 0) { $notesList = @("Bug fixes and performance improvements.") }

$ErrorActionPreference = "Stop"
$site = $PSScriptRoot
$root = Split-Path -Parent $site            # ...\rush
$src  = Join-Path $root "src"
$dist = Join-Path $root "dist"

if (-not $SiteUrl) {
  $urlFile = Join-Path $site "SITE_URL.txt"
  if (Test-Path $urlFile) { $SiteUrl = (Get-Content $urlFile -Raw).Trim() }
}
if (-not $SiteUrl) {
  throw "No site URL. Pass -SiteUrl 'https://YOUR-USER.github.io/rush' (or create SITE_URL.txt)."
}
$SiteUrl = $SiteUrl.TrimEnd('/')
if (-not $ExeUrl) { $ExeUrl = "$SiteUrl/Rush.exe" }

# 1) bump version
$csprojPath = Join-Path $src "RushLauncher.csproj"
$csproj = [System.IO.File]::ReadAllText($csprojPath)
$csproj = [regex]::Replace($csproj, "<Version>[^<]+</Version>", "<Version>$Version</Version>")
$csproj = [regex]::Replace($csproj, "<FileVersion>[^<]+</FileVersion>", "<FileVersion>$Version.0</FileVersion>")
[System.IO.File]::WriteAllText($csprojPath, $csproj, (New-Object System.Text.UTF8Encoding($false)))

# 1b) update the app's default manifest URL BEFORE building so it's compiled into the exe
$svcPath = Join-Path $src "Wpf\Services\UpdateService.cs"
$svc = [System.IO.File]::ReadAllText($svcPath)
$svc = [regex]::Replace($svc, 'DefaultManifestUrl\s*=\s*"[^"]*";', "DefaultManifestUrl = `"$SiteUrl/latest.json`";")
[System.IO.File]::WriteAllText($svcPath, $svc, (New-Object System.Text.UTF8Encoding($false)))

# 2) publish single-file exe
Set-Location $src
if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
dotnet publish -c Release -r win-x64 --self-contained true -o $dist --nologo | Out-Host
$exe = Join-Path $dist "Rush.exe"
if (-not (Test-Path $exe)) { throw "Publish failed: $exe not found" }

# 3) copy exe here
$siteExe = Join-Path $site "Rush.exe"
Copy-Item $exe $siteExe -Force

# 4) write latest.json
$sha = (Get-FileHash $siteExe -Algorithm SHA256).Hash.ToLowerInvariant()
$manifest = [ordered]@{
  version = $Version
  url     = $ExeUrl
  notes   = $notesList
  sha256  = $sha
}
$json = $manifest | ConvertTo-Json -Depth 4
[System.IO.File]::WriteAllText((Join-Path $site "latest.json"), $json, (New-Object System.Text.UTF8Encoding($false)))

# 5) remember the site URL
[System.IO.File]::WriteAllText((Join-Path $site "SITE_URL.txt"), "$SiteUrl`n")

Write-Host ""
Write-Host "Published v$Version"
Write-Host "  exe     : $siteExe ($([math]::Round((Get-Item $siteExe).Length/1MB,1)) MB)"
Write-Host "  manifest: $SiteUrl/latest.json"
Write-Host "  exe url : $ExeUrl"
Write-Host ""
Write-Host "Next: upload Rush.exe as a GitHub Release asset (tag v$Version), commit and push the site."
