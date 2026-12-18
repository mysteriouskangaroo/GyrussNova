[CmdletBinding()]
param([switch]$SkipPackaging, [switch]$SkipDeployment, [switch]$SkipPackageChecks)
$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'src/gyruss-nova/asm/build.ps1') -SkipPackaging:$SkipPackaging -SkipDeployment:$SkipDeployment -SkipPackageChecks:$SkipPackageChecks
