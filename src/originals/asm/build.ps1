[CmdletBinding()]
param([switch]$SkipPackaging)
. (Join-Path $PSScriptRoot '../../../tools/Project.ps1')
$arguments = @((Join-Path $ProjectRoot 'tools/project.py'),'build','--tree','originals')
if ($SkipPackaging) { $arguments += '--skip-packaging' }
Invoke-ProjectPython $arguments
