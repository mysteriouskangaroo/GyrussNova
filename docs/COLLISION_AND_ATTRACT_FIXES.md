# Collision timing and attract/initials resets

The local test archive now includes two corrections. Exact measurements and
package bindings are in [STABILITY_COLLISION_RESULTS.json](STABILITY_COLLISION_RESULTS.json).

## Player shots passing through enemies

The native590E dispatcher alternates ship and player-shot collision passes.
Player projectiles move5 radial units each frame through204A, so they travel10
between their collision checks. The old single-shot parked selector checked a
7-unit radial band. Depending on firing phase, a shot could cross that entire
band between checks. Moving formations/attackers also cross the original
11-unit routed-target window between checks; faster vectors aggravate that gap.
The previous tests placed shots directly on targets and therefore missed it.

The new motion regression reproduced18 missed aligned paths out of100 on the
previous archive: both parked-ring singles and moving single/paired shots.

- All three single-shot callers now use the existing11-unit parked radial
  selector5AE6. Single-shot angular tolerance remains DE0307; native parked
  identity order and twelve-target ring searches remain unchanged.
- Native/private player-shot mover scans now use the player-only5BC3 radial
  window `target_radius-shot_radius in [-15,+5]`. It includes the shot's travel
  and current route displacement between collision passes. Single and paired
  angular widths remain unchanged.
- Enemy-projectile/ship collision5B79 remains byte-identical to the canonical
  source build. The correction adds no pool scan, frame callback, RAM or clocks.

This is a bounded radial temporal tolerance; it does not store full previous
2D positions or perform pixel-perfect continuous collision. Future larger
movement presets need another review of the bound and angular sampling.

The expanded350-case regression executes the actual590E dispatcher and204A
projectile movement over time. All160 intended hits and190 genuine misses
pass, covering both collision phases, all three shot records, all13 routed
slots, the three parked rings, radial target speeds from-5 through+2,
single/paired shots, angular boundary misses and projectile consumption.
The separate parked-target suite retains432 hits,432 misses and432 actual
native50-point BCD commits.

## Resets after idle demos and initials

Both reports reproduce through the same attract return.4404 subtracts the
sum of4C09..4D08 from the current state, XORs02, then advances942C. The sum
must beFE. A score-display compatibility edit at4CF0 had replaced the native
three-byte `LD A,(070F)` with `LD A,6` plus NOP. Both draw the same instruction
panel because070F is still06, but the replacement changes that sum toF2.

Returning from state8 then selects state21 instead of9 and dispatches through
0000. The reset is reproducible after both demo completion and initials return.
It is not a watchdog or a table/stack write in these captured scenarios.

4CF0 now uses the original instruction. The native4404 arithmetic and dispatch
remain intact; the build now enforces the FE sum. Borrowed070F=06 is protected
alongside the other scoring constants. A regression test proves the build
rejects an altered state sum even when the full startup checksum is balanced.

The corrected archive completes40,000 no-input attract frames (about11 minutes
of emulated time), with18 recorded normal attract returns and no resets.
A separate real coin/start/death run seeds one high score, confirms all three
initials with actual button inputs, returns to attract and reaches15,000 frames
with no resets. No PC, clocks, lives or deaths are injected in that scenario;
the one declared fixture edit seeds the score RAM to guarantee qualification.

## Validation and limits

Source `b017428f6828`, archive `f6c66affc2cc`.
Source assembly, physical chip sizes, native integrity checks and exact-package
MAME boot pass.36 build/configuration unit tests pass. The capacity suite passes
85,835 checks including1,586 renderer cases; the quick score/leaderboard suite
passes361 cases/5,592 checks.

A separate15,000-frame original-clock live/raster run has no unexpected resets,
invalid shots, entry-cap violations, helper/table writes or clipped gameplay
pieces. Death cleanup also remains clean. Hardware timing still fails:
18.509115ms peak versus16.5000165ms, with three over-budget returns. These
functional fixes do not establish original-board timing or permit deployment.
The installed archive remains unchanged; use the rebuilt local package:

```powershell
.\tools\Start-Mame.ps1
```

Regression commands:

```powershell
python tools/test_collision_motion.py
python tools/test_survival_collision.py
python tools/test_stability.py idle
python tools/test_stability.py initials --frames 15000
python tools/test_score_width.py --quick
python tools/test_capacity.py
python tools/profile_object_pools.py --raster --stage 7
```

Failing packages/reports remain under
`src/gyruss-nova/build/stability-collision-before/`. The fixed package,
source/chips, fixture scripts and raw reports are preserved under
`src/gyruss-nova/build/stability-collision-validation/b017428f6828/`.
