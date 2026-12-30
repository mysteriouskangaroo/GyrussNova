[CmdletBinding()]
param([ValidateSet('originals','gyruss-nova')][string]$Tree = 'gyruss-nova', [switch]$Debugger, [switch]$NoDeveloperControls, [ValidateRange(1,256)][int]$Stage = 1)
if ($Tree -eq 'gyruss-nova' -and $Stage -gt 72) {
    throw 'Gyruss Nova ends on stage 72. Choose a stage from 1 to 72.'
}
$tools = Join-Path $PSScriptRoot 'tools'
. (Join-Path $tools 'Project.ps1')
Invoke-ProjectPython @((Join-Path $tools 'check_current.py'),$Tree)
$build = Join-Path $ProjectRoot "src/$Tree/build"
$verification = Get-Content -LiteralPath (Join-Path $build 'verification.json') -Raw | ConvertFrom-Json
$runtime = Join-Path $build 'interactive'
New-Item -ItemType Directory -Force -Path $runtime | Out-Null
$arguments = @('gyruss','-noreadconfig','-rompath',(Split-Path -Parent $verification.archive),'-window','-skip_gameinfo','-cfg_directory',(Join-Path $runtime 'cfg'),'-nvram_directory',(Join-Path $runtime 'nvram'),'-state_directory',(Join-Path $runtime 'sta'),'-snapshot_directory',(Join-Path $runtime 'snap'))
if ($Tree -eq 'gyruss-nova') {
    $stockPlugins = Join-Path (Split-Path -Parent (Resolve-ProjectPath $ProjectConfig.mame)) 'plugins'
    $novaPlugins = Join-Path $tools 'mame-plugins'
    $arguments += @('-plugins','-pluginspath',"$stockPlugins;$novaPlugins",'-plugin','novalives')
    Write-Host 'Tab > Plugin Options > Gyruss Nova > Extra lives. Reset to apply.'
}
if ($NoDeveloperControls -and $Stage -ne 1) { throw '-Stage requires developer controls.' }
if (-not $NoDeveloperControls) {
    $controlPath = (Join-Path $tools 'developer-controls.lua').Replace('\','/')
    $startStage = if ($Stage -eq 1) { 'nil' } else { [string]$Stage }
    "return { controls=[=[$controlPath]=], stage=$startStage }" | Set-Content -LiteralPath (Join-Path $runtime 'developer-settings.lua') -Encoding ASCII
    $arguments += @('-autoboot_delay','0','-autoboot_script',(Join-Path $tools 'start-developer.lua'))
    Write-Host 'Developer controls: F1 next board; Shift+F1 select (arrows, Enter).'
}
if ($Debugger) { $arguments += '-debug' }
Push-Location $runtime
try { & (Resolve-ProjectPath $ProjectConfig.mame) @arguments; if ($LASTEXITCODE -ne 0) { throw "MAME exited with $LASTEXITCODE" } }
finally { Pop-Location }
