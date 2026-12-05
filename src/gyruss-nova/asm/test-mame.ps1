[CmdletBinding()]
param([switch]$Installed)
. (Join-Path $PSScriptRoot '../../../tools/Project.ps1')
$command = if ($Installed) { 'installed' } else { 'smoke' }
Invoke-ProjectPython @((Join-Path $ProjectRoot 'tools/project.py'),$command,'--tree','gyruss-nova')
