[CmdletBinding()]
param([ValidateSet('originals','gyruss-nova')][string]$Tree = 'gyruss-nova', [switch]$Debugger)
. (Join-Path $PSScriptRoot 'Project.ps1')
Invoke-ProjectPython @((Join-Path $ProjectRoot 'tools/check_current.py'),$Tree)
$build = Join-Path $ProjectRoot "src/$Tree/build"
$verification = Get-Content -LiteralPath (Join-Path $build 'verification.json') -Raw | ConvertFrom-Json
$runtime = Join-Path $build 'interactive'
New-Item -ItemType Directory -Force -Path $runtime | Out-Null
$arguments = @('gyruss','-noreadconfig','-rompath',(Split-Path -Parent $verification.archive),'-window','-skip_gameinfo','-cfg_directory',(Join-Path $runtime 'cfg'),'-nvram_directory',(Join-Path $runtime 'nvram'),'-state_directory',(Join-Path $runtime 'sta'),'-snapshot_directory',(Join-Path $runtime 'snap'))
if ($Debugger) { $arguments += '-debug' }
Push-Location $runtime
try { & (Resolve-ProjectPath $ProjectConfig.mame) @arguments; if ($LASTEXITCODE -ne 0) { throw "MAME exited with $LASTEXITCODE" } }
finally { Pop-Location }
