# Death and respawn projectile cleanup

The expanded projectile pool left old bullet pictures on screen after a death.
Native `1AEC` temporarily uses logical records `9300..93D0` for fourteen ship
explosion particles. Native `1B4D` erases the original pictures at `9900..9937`,
but the expanded pool renders its bullets from `9E50..9E77`. Those relocated
pictures survived the erase. Once death suppression ended, the particle
identities could resume as shots using the leftover pictures.

The pre-fix regression failed at its first relocated bullet picture. A separate
15,000-frame, real-input board7 run observed seven death/READY cycles and nine
stale bullet pictures still present at resume. Native explosion pictures were
already clean; added enemy pictures were not responsible for those residues.

## Fix

Death completion at `1B6A` now calls `CAP_DEATH_SHOTS` at `2C28`, using the
fifteen unreachable bytes after the shot allocator's return. The helper enters
the existing cleanup at `9B79` with ten shot pictures selected. It clears all
ten relocated bullet radii and the extended/retired projectile identities.
It leaves private routed enemies and their pictures intact so that they can
return and park through the normal death barrier.

The helper returns `A=0, BC=0038`, replaying the displaced native erase count;
the hook then restores `HL=9900, DE=9901`. The original fourteen-particle erase,
startup/round checks and native `1B77` checksum remain enabled. ROM sizes,
clocks, scoring, progression settings, sound and graphics are unchanged.

## Leaving the demo on a credit

A coin during demo combat selects the start screen at `139D`. Its call at
`13A0` enters the full-screen erase at `0ECB`. That erase cleared the
original activity bytes but left the relocated shot radii intact. Each
display copy kept sending the same shots to both sprite banks.

At `0EF0` the erase now calls `CAP_CLEAN` to retire both shots and extra
movers. The helper returns DE set to 16 for the original activity loop.
This runs during a screen change and adds no work to regular combat frames.
The capacity fixtures exercise all ten shot positions and three mover views.

## Verification

Source `8fad117a8980`, archive `541d61035416`.

- Source assembly, chip sizes, integrity checks and complete-archive MAME boot pass.
- 33 build/configuration unit tests pass.
- Capacity fixtures pass 85,835 checks, including 1,586 renderer cases. The
  death fixture executes native particle creation, completion, projectile
  restart and both renderer banks. Cleared bullet pictures cannot enter the
  sprite queues; surviving private attackers still render.
- All 124 warning cleanup cases pass.
- A 15,000-frame original-clock live run completes nine death/READY cycles
  with zero stale bullet pictures, native particle residues or added pictures
  at resume. No unexpected resets, invalid shots, helper/table writes or
  clipped gameplay pieces were observed in this run.

Hardware timing still fails: peak NMI18.112630ms versus16.5000165ms, with six
over-budget returns. Deployment/export remain blocked and the installed ROM
archive was not replaced. These tests validate the reported cleanup scenarios;
they do not establish hardware readiness or every possible stack/timing case.

Run the rebuilt local archive with:

```powershell
.\tools\Start-Mame.ps1 -Stage 7
```

Regression commands are `python tools/test_capacity.py`,
`python tools/test_warning_cleanup.py`, and
`python tools/profile_object_pools.py --raster --stage 7`. The live observer's
`death_cleanup_audit` checks successful particle erasure and subsequent resume.

Exact bindings and before/after evidence are in
[DEATH_CLEANUP_RESULTS.json](DEATH_CLEANUP_RESULTS.json). The failing package
and its reports remain in `src/gyruss-nova/build/death-cleanup-before/`; the
fixed package/source/chips and raw reports are preserved in
`src/gyruss-nova/build/death-cleanup-validation/8fad117a8980/`.
