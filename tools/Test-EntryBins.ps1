param([Parameter(Mandatory=$true)][string]$Fixture,[Parameter(Mandatory=$true)][string]$SubImage,[Parameter(Mandatory=$true)][string]$Output)
$ErrorActionPreference='Stop'
Add-Type -Path (Join-Path $PSScriptRoot 'entry_bin_validation.cs')
$entrySub=[System.IO.File]::ReadAllBytes($SubImage)
[EntryBinValidator]::Setup($entrySub)
[EntryBinValidator]::SetupInner($entrySub)
$entryData=Get-Content -LiteralPath $Fixture -Raw|ConvertFrom-Json
foreach($entryCase in $entryData.cases) {
 [EntryBinValidator]::Add([int]$entryCase.id,[int]$entryCase.reverse,[int]$entryCase.phase,[int]$entryCase.stream,[int]$entryCase.offset,[bool]$entryCase.inner,[int[]]$entryCase.angles,[int[]]$entryCase.radii)
}
foreach($entryFormation in $entryData.formations) {
 [EntryBinValidator]::Prove([int]$entryFormation.id,[int[]]$entryFormation.bins)
 Write-Output "Proved formation $($entryFormation.id)"
}
@{passed=$true;bins_per_formation=16;formations=$entryData.formations;accepted_phase_cases=[EntryBinValidator]::Accepted;evaluated_fraction_classes=[EntryBinValidator]::EvaluatedFractionClasses;center_bearing_steps=[EntryBinValidator]::MaximumCenterSteps;outer_bearing_steps=[EntryBinValidator]::MaximumOuterSteps;max_arrow_error_degrees=[EntryBinValidator]::MaximumError;fraction_values_per_axis=256;chance_frame_phases=4;centering_modes=2;max_crossing_frame_distance=[EntryBinValidator]::MaximumCrossingDistance}|ConvertTo-Json -Depth 10|Set-Content -LiteralPath $Output -Encoding utf8
