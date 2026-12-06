param([switch]$Check, [switch]$Intro)

$ErrorActionPreference = 'Stop'
$bin = $PSScriptRoot
$root = Split-Path -Parent $bin
. (Join-Path $bin 'dependencies.ps1')

$exe = Join-Path $bin 'larp.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
    throw 'Get the Windows NVIDIA release ZIP, or run Build-Windows.ps1 from the source folder first.'
}
$shaders = Join-Path $bin 'shader-replace'
if (-not (Test-Path -LiteralPath $shaders -PathType Container) -or
    -not (Get-ChildItem -LiteralPath $shaders -Filter '*.dxil' -File | Select-Object -First 1)) {
    throw 'The replacement shaders are missing. Re-extract the Windows NVIDIA release ZIP or rebuild from source.'
}
$missing = @(Get-MissingRuntimeFiles -Bin $bin -VerifyHash:$Check)
if ($missing.Count) { throw "Missing or invalid runtime files: $($missing -join ', '). Run Setup.cmd." }

$system = [Environment]::SystemDirectory
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll') {
    if (-not (Test-Path -LiteralPath (Join-Path $system $dll) -PathType Leaf)) {
        throw 'Install the Microsoft Visual C++ x64 Redistributable linked in the README.'
    }
}
$gameFile = Join-Path $root 'game-dir.txt'
if (-not (Test-Path -LiteralPath $gameFile -PathType Leaf)) { throw 'Run Setup.cmd to select the game folder.' }
$game = (Get-Content -LiteralPath $gameFile -TotalCount 1).Trim()
$title = Join-Path $game 'game_scarlett_master.exe'
if (-not (Test-Path -LiteralPath $title -PathType Leaf)) { throw 'Game folder is unavailable. Run Setup.cmd again.' }

$options = @{ frame_rate = '60'; stream_budget = 'default' }
$optionsFile = Join-Path $root 'options.ini'
if (Test-Path -LiteralPath $optionsFile) {
    foreach ($line in Get-Content -LiteralPath $optionsFile) {
        $value = ($line -replace '[;#].*$', '').Trim()
        if (-not $value) { continue }
        $key, $setting = $value -split '=', 2 | ForEach-Object { $_.Trim() }
        if ($null -eq $setting -or -not $options.ContainsKey($key)) { throw "Unknown options.ini entry: $line" }
        $options[$key] = $setting
    }
}
if ($options.frame_rate -notin '30', '40', '60') { throw 'options.ini frame_rate must be 30, 40 or 60.' }
if ($options.stream_budget -notmatch '^(default|[1-9][0-9]{0,6})$') {
    throw 'options.ini stream_budget must be default or a positive number of MB.'
}
if ($Check) {
    Write-Host 'HappyNvidia setup verified for Series S. No game process was started.'
    exit 0
}

Get-ChildItem Env:LARP_* | ForEach-Object { Remove-Item -LiteralPath ('Env:' + $_.Name) }
$env:LARP_CACHE_DIR = Join-Path $root 'cache'
$env:LARP_DATA_DIR = Join-Path $root 'data'
$env:LARP_FRAME_RATE = $options.frame_rate
$env:LARP_DLSS_PATH = Join-Path $bin 'dlss'
$env:LARP_FSR_PATH = Join-Path $bin 'fsr'
$env:LARP_DS_TRIGGERS = '1'
$env:LARP_PROMPTS = 'auto'
$env:LARP_MOUSE_CAMERA = 'direct'
$env:LARP_TRAINER = '1'

$logs = Join-Path $root 'logs'
[void][IO.Directory]::CreateDirectory($logs)
$arguments = @('run', ('"' + $title + '"'), '--execute', '--console', 'series-s')
if ($options.stream_budget -ne 'default') { $arguments += @('--stream-budget', $options.stream_budget) }
$arguments += '--'
if (-not $Intro) { $arguments += '-skipToIIS' }
$process = Start-Process -FilePath $exe -ArgumentList $arguments -WorkingDirectory $root -NoNewWindow -PassThru `
    -RedirectStandardOutput (Join-Path $logs 'play.log') -RedirectStandardError (Join-Path $logs 'play.log.err')
$null = $process.Handle
$process.WaitForExit()
if ($process.ExitCode -ne 0) { Write-Host "HappyNvidia exited with code $($process.ExitCode). See the logs folder." }
exit $process.ExitCode
