param([string]$GameDir)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'dependencies.ps1')

if (-not [Environment]::Is64BitOperatingSystem) { throw 'HappyNvidia requires 64-bit Windows.' }
if (-not (Test-Path -LiteralPath (Join-Path $PSScriptRoot 'larp.exe') -PathType Leaf)) {
    throw 'Get the Windows NVIDIA release ZIP, or run Build-Windows.ps1 from the source folder first.'
}
if (-not $GameDir) { $GameDir = Read-Host 'Enter your game folder (the folder containing game_scarlett_master.exe)' }
if (-not $GameDir) { throw 'Enter the game folder to continue.' }
$GameDir = $GameDir.Trim().Trim('"')
if (-not (Test-Path -LiteralPath (Join-Path $GameDir 'game_scarlett_master.exe') -PathType Leaf)) {
    throw "Cannot find game_scarlett_master.exe in $GameDir. Run Setup.cmd again and select the correct folder."
}
$gamePath = (Resolve-Path -LiteralPath $GameDir).Path

Install-RuntimeFiles -Bin $PSScriptRoot
$profile = Join-Path $root 'data/7952987A'
$settings = Join-Path $profile 'settings.ini'
if (-not (Test-Path -LiteralPath $settings)) {
    [void][IO.Directory]::CreateDirectory($profile)
    Copy-Item -LiteralPath (Join-Path $root 'defaults/settings.ini') -Destination $settings
}
Set-Content -LiteralPath (Join-Path $root 'game-dir.txt') -Value $gamePath -Encoding UTF8
Write-Host 'Setup complete. Start the game with Play-Series-S.cmd.'
