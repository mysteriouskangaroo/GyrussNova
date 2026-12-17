# Fit warning bearings/bins using the exhaustive source-built path fixture.
# Produces a reviewable JSON proposal; never edits assembly or ROMs.
param([Parameter(Mandatory=$true)][string]$Fixture,
      [Parameter(Mandatory=$true)][string]$SubImage,
      [Parameter(Mandatory=$true)][string]$Output,[int]$StartId=0)
$ErrorActionPreference='Stop'
$progressionRoot=Split-Path -Parent $PSScriptRoot
Add-Type -Path (Join-Path $PSScriptRoot 'entry_bin_validation.cs')
$entrySubBytes=[IO.File]::ReadAllBytes($SubImage)
[EntryBinValidator]::Setup($entrySubBytes)
[EntryBinValidator]::SetupInner($entrySubBytes)
$data=Get-Content -LiteralPath $Fixture -Raw|ConvertFrom-Json
foreach($c in $data.cases){[EntryBinValidator]::Add($c.id,$c.reverse,$c.phase,$c.stream,$c.offset,$c.inner,[int[]]$c.angles,[int[]]$c.radii)}
$result=@()
$catalog=Get-Content (Join-Path $progressionRoot 'src/gyruss-nova/asm/formation-catalog.json') -Raw|ConvertFrom-Json
foreach($f in $catalog.formations){
 if($f.id-lt $StartId -or ($f.id-band 2)-ne 0){continue}
 $ids=@(for($profile=0;$profile-lt ($data.formations.Count/48);$profile++) {
  $f.id+48*$profile
  ($f.id-bxor 2)+48*$profile
 })
 $valid=$true
 foreach($id in $ids){try{[EntryBinValidator]::Prove($id,[int[]]$f.entry_rotation_bins)}catch{$valid=$false;break}}
 if($valid){$result+=@{id=$f.id;offset=$f.arrow_offset;bins=$f.entry_rotation_bins;bias=$f.entry_bin_bias};Write-Output "Already proved $($f.id)";continue}
 $offsets=@(((-120)..120)|Where-Object{($_%8)-eq 0 -and $_-ne 0}|Sort-Object {[Math]::Abs($_-$f.arrow_offset)})
 $found=$false
 $previous=$f.arrow_offset
 foreach($offset in $offsets){
  foreach($id in $ids){[EntryBinValidator]::SetOffset($id,$offset,$previous)}
  $previous=$offset
  $safe=@(0..31|ForEach-Object{$_*4})
  foreach($id in $ids){
   $good=[EntryBinValidator]::Safe($id)
   $safe=@($safe|Where-Object{$_-in $good})
   if($safe.Count-lt 2){break}
  }
  foreach($bias in @(0,4)){
   $options=@($safe|Where-Object{($_%8)-eq $bias})
   if($options.Count-lt 2){continue}
   $first=$options[0];$second=$options|Sort-Object {[Math]::Abs($_-($first+64))}|Select-Object -First 1
   if($second-eq $first){$second=$options[1]}
   $bins=@($first,$second,($first+128),($second+128))
   $result+=@{id=$f.id;offset=$offset;bins=$bins;bias=$bias};$found=$true
   Write-Output "Repaired $($f.id) offset $offset bins $bins";break
  }
  if($found){break}
 }
 $result|ConvertTo-Json -Depth 5|Set-Content -LiteralPath $Output -Encoding utf8
 if(-not $found){throw "No proven common bins for $($f.id)"}
}
$result|ConvertTo-Json -Depth 5|Set-Content -LiteralPath $Output -Encoding utf8
