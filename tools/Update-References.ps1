[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content (Join-Path $root 'docs/references/manifest.json') -Raw | ConvertFrom-Json
foreach ($item in $manifest) {
    $destination = Join-Path $root $item.path
    $temporary = $destination + '.download'
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $item.url -OutFile $temporary
        if ((Get-FileHash $temporary -Algorithm SHA256).Hash.ToLowerInvariant() -ne $item.sha256) {
            throw "Reference integrity check failed: $($item.path)"
        }
        Move-Item -LiteralPath $temporary -Destination $destination -Force
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
    }
}
Write-Output "Restored $($manifest.Count) pinned reference files."
