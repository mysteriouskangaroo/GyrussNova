[CmdletBinding()]
param([ValidatePattern('^\d{8}$')][string]$Date = (Get-Date -Format 'yyyyMMdd'))
. (Join-Path $PSScriptRoot 'tools/Project.ps1')
& (Join-Path $PSScriptRoot 'build.ps1')
Invoke-ProjectPython @((Join-Path $ProjectRoot 'tools/project.py'),'release','--date',$Date)
