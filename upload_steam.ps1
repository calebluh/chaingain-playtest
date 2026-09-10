# upload_steam.ps1
# Uploads steam_build\content\windows to Steam using SteamPipe.
# Prereqs: the Steamworks SDK's steamcmd on PATH (or set the STEAMCMD environment variable),
#          and steam\app_build.vdf + steam\depot_build_windows.vdf filled in with your IDs.
param(
    [Parameter(Mandatory = $true)][string]$Username,
    [string]$Branch = "beta"
)
$ErrorActionPreference = "Stop"

$steamcmd = $env:STEAMCMD
if (-not $steamcmd) {
    $cmd = Get-Command steamcmd -ErrorAction SilentlyContinue
    if ($cmd) { $steamcmd = $cmd.Source }
}
if (-not $steamcmd) {
    throw 'steamcmd not found. Install the Steamworks SDK and add tools\ContentBuilder\builder to PATH, or set the STEAMCMD environment variable.'
}

$vdf = (Resolve-Path "steam\app_build.vdf").Path
$vdfText = Get-Content $vdf -Raw
$depotText = Get-Content "steam\depot_build_windows.vdf" -Raw
if ($vdfText -match 'YOUR_APP_ID' -or $vdfText -match 'YOUR_DEPOT_ID' -or $depotText -match 'YOUR_DEPOT_ID') {
    throw 'Edit steam\app_build.vdf and steam\depot_build_windows.vdf: replace YOUR_APP_ID / YOUR_DEPOT_ID with the IDs from your Steamworks App Admin page.'
}
if (-not (Test-Path "steam_build\content\windows\ChainGain.exe")) { throw "Run .\build_steam.ps1 first." }

# Point the build at the requested branch (pass -Branch "" to upload without setting any branch live)
$tmpVdf = Join-Path (Resolve-Path "steam").Path "app_build_run.vdf"
($vdfText -replace '"SetLive"\s+"[^"]*"', ('"SetLive" "' + $Branch + '"')) | Set-Content $tmpVdf -Encoding ASCII

Write-Host "Uploading to Steam (branch: '$Branch')..." -ForegroundColor Cyan
& $steamcmd +login $Username +run_app_build $tmpVdf +quit
Remove-Item $tmpVdf -Force -ErrorAction SilentlyContinue
Write-Host "Done. Verify the build on the Steamworks 'Builds' page (set the branch live there if SetLive was empty)." -ForegroundColor Green
