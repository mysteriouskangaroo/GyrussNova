[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$version = '1.24.1'
$download = Join-Path $PSScriptRoot "downloads/sjasmplus-$version.win.zip"
$expected = '00e8daabdc27903229d9cfe894e3efed371190cbf0348de0553ba291fdbcc2e4'
New-Item -ItemType Directory -Force -Path (Split-Path $download) | Out-Null
Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/z00m128/sjasmplus/releases/download/v$version/sjasmplus-$version.win.zip" -OutFile $download
if ((Get-FileHash -LiteralPath $download -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
    throw 'Assembler archive failed its pinned download integrity check.'
}
Expand-Archive -LiteralPath $download -DestinationPath (Join-Path $PSScriptRoot "sjasmplus-$version") -Force
Write-Output 'Installed SjASMPlus 1.24.1 (Windows). For other hosts, build the same release and pass --assembler to tools/project.py.'
