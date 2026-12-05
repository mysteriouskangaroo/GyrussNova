[CmdletBinding()]
param([ValidateSet('originals','gyruss-nova')][string]$Tree = 'originals')
. (Join-Path $PSScriptRoot 'Project.ps1')
Invoke-ProjectPython @((Join-Path $ProjectRoot 'tools/check_current.py'),$Tree,'--source-only')
$headless = Join-Path (Resolve-ProjectPath $ProjectConfig.ghidra) 'support/analyzeHeadless.bat'
$project = Join-Path $ProjectRoot "src/$Tree/ghidra"
$build = Join-Path $ProjectRoot "src/$Tree/build"
$settings = Join-Path $ProjectRoot 'build/ghidra-settings'
$verification = Get-Content -LiteralPath (Join-Path $build 'verification.json') -Raw | ConvertFrom-Json
if ($verification.status -ne 'passed') { throw "Build $Tree before Ghidra import." }
New-Item -ItemType Directory -Force -Path $project,$settings | Out-Null
$priorJavaOptions = $env:JAVA_TOOL_OPTIONS
$env:JAVA_TOOL_OPTIONS = "-Duser.home=$settings"
$report = Join-Path $build 'ghidra-analysis.json'
@{status='running'; source_sha256=$verification.source_sha256} | ConvertTo-Json | Set-Content -LiteralPath $report -Encoding UTF8
try {
    foreach ($cpu in @('main','sub')) {
        $image = Join-Path $build $(if ($cpu -eq 'main') { 'cpu-main.bin' } else { 'cpu-sub-physical.bin' })
        $language = if ($cpu -eq 'main') { 'z80:LE:16:default' } else { '6809:BE:16:default' }
        $listing = Join-Path $build "ghidra-$cpu.txt"
        $log = Join-Path $build "ghidra-$cpu.log"
        if (Test-Path -LiteralPath $listing) { Remove-Item -LiteralPath $listing }
        if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log }
        $arguments = @($project, 'Gyruss', '-import', $image, '-overwrite', '-processor', $language, '-scriptPath', (Join-Path $ProjectRoot 'tools/ghidra_scripts'))
        if ($cpu -eq 'main') { $arguments += @('-preScript','SeedGyruss.java') }
        else { $arguments += @('-loader','BinaryLoader','-loader-baseAddr','0xe000','-noanalysis','-postScript','SeedGyrussKonami1.java',(Join-Path $build 'konami1-decode.txt')) }
        $arguments += @('-postScript','AnnotateGyrussGameplay.java',(Join-Path $ProjectRoot 'tools/analysis-labels.tsv'),$cpu)
        $arguments += @('-postScript','AnnotateGyrussGameplay.java',(Join-Path $ProjectRoot "tools/analysis-labels-$Tree.tsv"),$cpu)
        $arguments += @('-postScript','ExportGyruss.java',$listing,'-analysisTimeoutPerFile','120','-log',(Join-Path $build "ghidra-$cpu.log"),'-scriptlog',(Join-Path $build "ghidra-$cpu-scripts.log"))
        & $headless @arguments
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $listing)) { throw "Ghidra import failed: $cpu" }
        if (Select-String -LiteralPath $log -Pattern 'REPORT SCRIPT ERROR:|Error running script|Failed to compile|ERROR.*\.java' -Quiet) { throw "Ghidra script failed: inspect $log" }
        if (-not (Select-String -LiteralPath $listing -Pattern '^Instructions: [1-9][0-9]+$' -Quiet)) { throw "Ghidra exported no instructions: $cpu" }
    }
    @{status='passed'; source_sha256=$verification.source_sha256; views=@('main Z80','Konami-1 selectively decoded opcodes'); limits='Reachable static code only; computed branches and data tables need manual analysis.'} | ConvertTo-Json | Set-Content -LiteralPath $report -Encoding UTF8
} catch {
    @{status='failed'; error=$_.Exception.Message; source_sha256=$verification.source_sha256} | ConvertTo-Json | Set-Content -LiteralPath $report -Encoding UTF8
    throw
} finally { $env:JAVA_TOOL_OPTIONS = $priorJavaOptions }
