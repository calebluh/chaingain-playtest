# build_steam.ps1
# Builds a clean, Steam-ready Windows folder (no console, no dev files, no steam_appid.txt).
#   Output: steam_build\content\windows\               (upload this folder as your Windows depot)
#           steam_build\ChainGain_Windows_<version>.zip (handy for direct beta testers)
param(
    [string]$Version = ""
)
$ErrorActionPreference = "Stop"
$root = (Get-Location).Path

if (-not $Version) {
    $m = Select-String -Path "main.lua" -Pattern '_G.GAME_VERSION\s*=\s*"([^"]+)"' | Select-Object -First 1
    if ($m) { $Version = $m.Matches[0].Groups[1].Value } else { $Version = "dev" }
}
Write-Host "==> Building Chain Gain $Version for Steam (Windows x64)" -ForegroundColor Cyan

# 0. Make sure no running copy holds file locks
Stop-Process -Name "ChainGain" -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 300

# 1. Sanity checks that catch the classic "shipped a dev build" mistakes
$conf = Get-Content "conf.lua" -Raw
if ($conf -match 't\.console\s*=\s*true') { throw "conf.lua has t.console = true - turn it off before shipping." }
$main = Get-Content "main.lua" -Raw
if ($main -match '(?m)^\s*_G\.DEV_MODE\s*=\s*true') { throw "main.lua has DEV_MODE forced on." }
if ($main -match 'C:/Users/') { throw "main.lua still references a local user path." }

# 2. Package the game into a .love archive (POSIX forward slashes required by LOVE)
New-Item -ItemType Directory -Path "steam_build" -Force | Out-Null
$loveFile = Join-Path $root "steam_build\ChainGain.love"
$zipTmp   = Join-Path $root "steam_build\ChainGain.zip"
if (Test-Path $loveFile) { Remove-Item $loveFile -Force }
if (Test-Path $zipTmp)   { Remove-Item $zipTmp -Force }

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($zipTmp, [System.IO.Compression.ZipArchiveMode]::Create)
$skipExt = @(".md", ".svg", ".py", ".psd", ".txt", ".ps1")
foreach ($target in @("src", "assets")) {
    Get-ChildItem -Path $target -Recurse -File | ForEach-Object {
        if ($skipExt -contains $_.Extension.ToLower()) { return }
        if ($_.FullName -like "*\assets\templates\*") { return }
        if ($_.FullName -like "*\src\backup_pre_2.5d\*") { return }
        $rel = $_.FullName.Substring($root.Length + 1).Replace("\", "/")
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel) | Out-Null
    }
}
foreach ($f in @("main.lua", "conf.lua")) {
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $root $f), $f) | Out-Null
}
$zip.Dispose()
Rename-Item -Path $zipTmp -NewName "ChainGain.love" -Force

# 3. LOVE 11.5 runtime (downloaded once and cached in love_dist/)
$loveUrl = "https://github.com/love2d/love/releases/download/11.5/love-11.5-win64.zip"
if (-not (Test-Path "love_dist\extracted\love-11.5-win64\love.exe")) {
    New-Item -ItemType Directory -Path "love_dist" -Force | Out-Null
    Write-Host "Downloading LOVE 11.5 runtime..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri $loveUrl -OutFile "love_dist\love-11.5-win64.zip"
    Expand-Archive -Path "love_dist\love-11.5-win64.zip" -DestinationPath "love_dist\extracted" -Force
}
$loveDir = Join-Path $root "love_dist\extracted\love-11.5-win64"

# 4. Assemble the depot folder
$content = Join-Path $root "steam_build\content\windows"
if (Test-Path $content) { Remove-Item $content -Recurse -Force }
New-Item -ItemType Directory -Path $content -Force | Out-Null
Copy-Item (Join-Path $loveDir "*.dll") $content
Copy-Item (Join-Path $loveDir "license.txt") (Join-Path $content "LOVE-license.txt")

# Fuse love.exe + ChainGain.love -> ChainGain.exe (binary concatenation)
$exeOut = Join-Path $content "ChainGain.exe"
$bytes = [System.IO.File]::ReadAllBytes((Join-Path $loveDir "love.exe")) + [System.IO.File]::ReadAllBytes($loveFile)
[System.IO.File]::WriteAllBytes($exeOut, $bytes)

# Optional: embed the icon into the exe if rcedit is available on PATH
$rcedit = Get-Command rcedit -ErrorAction SilentlyContinue
$ico = Join-Path $root "steam\ChainGain.ico"
if ($rcedit -and (Test-Path $ico)) {
    & $rcedit.Source $exeOut --set-icon $ico
    Write-Host "Embedded steam\ChainGain.ico into ChainGain.exe" -ForegroundColor Green
} else {
    Write-Host "NOTE: rcedit not found (or steam\ChainGain.ico missing) - the exe keeps the LOVE icon; the in-game window icon is still yours." -ForegroundColor DarkYellow
}

# 5. Zip for direct distribution
$zipOut = Join-Path $root "steam_build\ChainGain_Windows_$Version.zip"
if (Test-Path $zipOut) { Remove-Item $zipOut -Force }
Compress-Archive -Path (Join-Path $content "*") -DestinationPath $zipOut -Force

Write-Host ""
Write-Host "Build complete." -ForegroundColor Green
Write-Host "  Depot folder : $content"
Write-Host "  Zip          : $zipOut"
Write-Host "  Smoke test   : $exeOut"
Write-Host "Next: fill in steam\app_build.vdf (AppID / DepotID) and run .\upload_steam.ps1 -Username <steam-login>" -ForegroundColor Cyan

