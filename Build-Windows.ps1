$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    cargo build --release --locked -p larp
    if ($LASTEXITCODE -ne 0) { throw "Cargo build failed with exit code $LASTEXITCODE." }

    $bin = Join-Path $PSScriptRoot 'windows/bin'
    $target = if ($env:CARGO_TARGET_DIR) { $env:CARGO_TARGET_DIR } else { 'target' }
    Copy-Item -LiteralPath (Join-Path $target 'release/larp.exe') -Destination (Join-Path $bin 'larp.exe') -Force
    Copy-Item -LiteralPath 'target/shader-replace' -Destination $bin -Recurse -Force
    Write-Host 'Build complete. Run windows\Setup.cmd, then windows\Play-Series-S.cmd.'
} finally {
    Pop-Location
}
