# Install versioned runtime files from their vendors. Archive entries use explicit names.
$dlss = 'https://github.com/NVIDIA/DLSS/raw/9981c6350dc58c0ce21f024fd65e31e851c31689/lib/Windows_x86_64/rel'
$fsr = 'https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/raw/7539ae8b6568ad29ed78a753404351daf3b5cca7/Kits/FidelityFX/signedbin'
$downloads = @(
    @{
        Url = 'https://api.nuget.org/v3-flatcontainer/microsoft.direct3d.d3d12/1.620.2/microsoft.direct3d.d3d12.1.620.2.nupkg'
        Hash = '70489669C2BBEAF318B62D72B0AC3E753D521387BFC848C9763791C4E920BFCC'
        Files = [ordered]@{
            'build/native/bin/x64/D3D12Core.dll' = 'D3D12/D3D12Core.dll'
            'build/native/bin/x64/d3d12SDKLayers.dll' = 'D3D12/d3d12SDKLayers.dll'
            'LICENSE.txt' = 'D3D12/LICENSE.txt'
        }
    },
    @{
        Url = 'https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20-win32-x64.zip'
        Hash = '368BED8B24E44AD9EA372990814F2343FCFB9E468ABB7F8F4A3BC146C7304752'
        Files = [ordered]@{ 'SDL3.dll' = 'SDL3.dll'; 'LICENSE.txt' = 'SDL3-LICENSE.txt' }
    },
    @{
        Url = "$dlss/nvngx_dlss.dll"
        Hash = 'D00B5B0AB29C3CA101B70C3A5ECB3A01B7EF33766A3383A28A18623083E6123E'
        File = 'dlss/nvngx_dlss.dll'
    },
    @{
        Url = "$fsr/amd_fidelityfx_loader_dx12.dll"
        Hash = 'E2191D3C0828BE45EB8AFFD4E3EC0378F2293ADC345B772A7170EDCF3B021ECB'
        File = 'fsr/amd_fidelityfx_loader_dx12.dll'
    },
    @{
        Url = "$fsr/amd_fidelityfx_upscaler_dx12.dll"
        Hash = 'AAD4FCCCCB29084A655F9A4F9F613BD22C8C03FB4A0F8840148CC6543B4CCACE'
        File = 'fsr/amd_fidelityfx_upscaler_dx12.dll'
    },
    @{
        Url = "$fsr/amd_fidelityfx_framegeneration_dx12.dll"
        Hash = 'E6843252F58B0341A0D80F6A20BC0D840643EE95BC48C22CAC08745344577BB6'
        File = 'fsr/amd_fidelityfx_framegeneration_dx12.dll'
    }
)

$requiredDlls = [ordered]@{
    'D3D12/D3D12Core.dll' = '70A6D47D335B4A15180544C01A35B84474522A369DC582D85FE057313A3AEAA0'
    'D3D12/d3d12SDKLayers.dll' = '3140822F550003D322B0A0681E0C40AF7364C561296A1D7EEB96B3258C9CD32D'
    'SDL3.dll' = '66844F10251CC1C10619ED5D8E4E3224F564900EE6D69BA87D63DE782ADDAE40'
}
foreach ($download in $downloads) {
    if ($download.File) { $requiredDlls[$download.File] = $download.Hash }
}

function Get-RuntimeSha256([string]$Path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $stream = [IO.File]::OpenRead($Path)
    try {
        [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '')
    } finally {
        $stream.Dispose()
        $sha.Dispose()
    }
}

function Get-MissingRuntimeFiles([string]$Bin, [switch]$VerifyHash) {
    foreach ($relativePath in $requiredDlls.Keys) {
        $path = Join-Path $Bin $relativePath
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or
            ($VerifyHash -and (Get-RuntimeSha256 $path) -ne $requiredDlls[$relativePath])) {
            $relativePath
        }
    }
}

function Install-RuntimeFiles([string]$Bin) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = 'SilentlyContinue'
    $missing = @(Get-MissingRuntimeFiles -Bin $Bin -VerifyHash)
    foreach ($download in $downloads) {
        $targets = @(if ($download.Files) { $download.Files.Values } else { $download.File })
        if (-not ($targets | Where-Object { $_ -in $missing -or -not (Test-Path -LiteralPath (Join-Path $Bin $_) -PathType Leaf) })) {
            continue
        }

        $part = Join-Path $Bin ('.download-' + [guid]::NewGuid().ToString('N'))
        try {
            Write-Host "Downloading $($targets[0])"
            Invoke-WebRequest -Uri $download.Url -OutFile $part -UseBasicParsing -TimeoutSec 120
            if ((Get-RuntimeSha256 $part) -ne $download.Hash) {
                throw "Download checksum mismatch for $($targets[0])."
            }
            if ($download.Files) {
                $zip = [IO.Compression.ZipFile]::OpenRead($part)
                try {
                    foreach ($entryName in $download.Files.Keys) {
                        $entry = $zip.GetEntry($entryName)
                        if (-not $entry) { throw "Vendor archive does not contain $entryName." }
                        $destination = Join-Path $Bin $download.Files[$entryName]
                        [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
                        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $destination, $true)
                    }
                } finally {
                    $zip.Dispose()
                }
            } else {
                $destination = Join-Path $Bin $download.File
                [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
                Move-Item -LiteralPath $part -Destination $destination -Force
            }
        } finally {
            if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part }
        }
    }
    $remaining = @(Get-MissingRuntimeFiles -Bin $Bin -VerifyHash)
    if ($remaining.Count) { throw "Incomplete runtime files: $($remaining -join ', '). Run Setup.cmd again." }
}
