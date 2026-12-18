[CmdletBinding()]
param([switch]$SkipPackaging, [switch]$SkipDeployment, [switch]$SkipPackageChecks)
. (Join-Path $PSScriptRoot '../../../tools/Project.ps1')
$arguments = @((Join-Path $ProjectRoot 'tools/project.py'),'build','--tree','gyruss-nova')
if ($SkipPackaging) { $arguments += '--skip-packaging' }
if ($SkipDeployment) { $arguments += '--skip-deployment' }
if ($SkipPackageChecks) { $arguments += '--skip-package-checks' }
Invoke-ProjectPython $arguments
