# Frame budget and slot trials

Keep the workbook and all 12 ordinary mover slots, the converter slot and
10 shot slots. The isolated lower-capacity builds still missed the 16.5000165 ms
deadline. The original-clock timing gate remains open and deployment stays blocked.

## Whole updates

Each row is one headless MAME tour at difficulty 8 starting at stage 25 or 49.
The two standard rows use the current workbook. Accelerated rows use copies
with the same movement and spacing settings as the [entry trials](ENTRY_STEPS.md).
Independent enemy movement stays at 100%. Stage 25 uses Entry 150%, Chance
175% and Chance gap 150%. Stage 49 uses 125%, 150% and 125% respectively.
Chance speed multiplies Entry. No runtime data substitutions were used.

| Start and build | Regular late / total | Regular peak ms | Chance late / total | Chance peak ms | Nested entries |
|---|---:|---:|---:|---:|---:|
| 25 standard before | 5 / 12269 | 18.145 | 0 / 1826 | 14.198 | 0 |
| 25 standard after | 3 / 12107 | 17.082 | 0 / 1990 | 13.477 | 0 |
| 25 accelerated before | 484 / 12549 | 22.040 | 57 / 1002 | 19.939 | 6 |
| 25 accelerated after | 399 / 12669 | 20.490 | 56 / 973 | 18.674 | 2 |
| 25 accelerated 11 movers | 465 / 12515 | 20.689 | 34 / 1081 | 18.858 | 5 |
| 25 accelerated 9 shots | 449 / 12632 | 20.827 | 28 / 990 | 19.540 | 1 |
| 49 accelerated before | 316 / 12551 | 21.057 | 6 / 1226 | 17.389 | 1 |
| 49 accelerated after | 256 / 12674 | 21.629 | 1 / 1169 | 17.130 | 0 |
| 49 accelerated 11 movers | 343 / 12683 | 22.436 | 1 / 1070 | 17.082 | 3 |
| 49 accelerated 9 shots | 162 / 12768 | 20.332 | 1 / 1167 | 17.437 | 2 |

Counts exclude nested updates and their interrupted parents. No unexpected
resets occurred. Instruction timing affects refresh-register samples, so the
tours can encounter different enemies and shots. A change in late-frame count
does not directly measure CPU savings. In particular, 9 shots did better on
stage 49 but had two nested entries and did worse on stage 25.

For live regular combat (state 7, ship FF), mean update time went from
11.505 to 11.571 ms at standard speed, 12.809 to 12.187 ms at accelerated
stage 25 and 12.528 to 12.291 ms at accelerated stage 49. These results fall
short of a 15-20% overall reduction. At standard speed the 95th percentile
fell from 14.473 to 14.310 ms, or 14.899 to 14.665 ms with the beam present
at either end of the update. The slowest standard update took 17.082 ms,
above the beam subset's peak of 16.762 ms. The accelerated stage 25 peak
spent 10.203 ms updating moving enemies, including their firing and art.
Overlapping routine measurements cannot be summed.

## Costs with controlled inputs

* CAP_LOAD_PROFILE checks the board and pending entry count in 9E30..31.
  A cleared valid byte forces a reload. Entry changes recompute admission
  without resetting beam width or rolling the hazard timers again. The profile
  section at the standard peak fell from 200.5 to 24.4 microseconds.
* Shot setup subtracts groups of eight for small divisors, then executes the
  same final subtraction for the remainder. The slowest of 4096 matched shots
  fell from 4407 to 3204 Z80 cycles, saving 0.392 ms. Sharing the phase test
  freed space for the parked stride setup. The art comparison includes 768
  cases across 2D1A, 2D5C and 2D81.
* On Chance stages, 23B0 still advances both animation clocks. The empty
  parked pass fell from 1.083 to 0.074 ms at the Chance peak. The gate adds
  49 cycles (0.016 ms) on regular stages. All 34 matched regular fixtures
  preserved game RAM and write order. The live stage 25 star audit saw 1579
  adaptive calls in 1579 frames, zero occupied or visible parked positions
  and zero frozen stars. The raster audit saw zero queue tails in 25669 builds.
* With 32 fixed phases at 150% Entry, dropping one ordinary mover saved
  0.043 ms with empty slots or 0.678 ms with all slots populated. Dropping
  one shot saved 0.028 ms empty or 0.124 ms full. The full cases simulate
  one fewer live object. These measurements cover the corresponding update
  routines alone. Stage 25 already limits ring attackers to 11 and shots to 9.
  Stage 49 allows 12 and 10, so either reduction also changes admission there.

## Reproduction

Use the project build with -SkipDeployment -SkipPackageChecks. For accelerated
copies, repeat the three C/E/F triples (100/100/100, 150/175/150, 125/150/125)
across the eleven Tuning rows. For reduced trials set ordinary_movers to 11
or enemy_bullets to 9 in the copy's slots.json. Clamp I:L or N respectively
in the workbook copy. Rebuild each copy before measuring.

Run tools/profile_motion_budget.py --stage 25 --beam-audit and repeat at 49.
Run tools/benchmark_pool_costs.py --current inside each compiled trial.
Use tools/profile_object_pools.py --stage 25 --raster on the standard build.
The shot and native-speed comparisons use --before with the preserved
combat-speed/pre-budget directory under the Nova build output. The parked
comparison uses combat-speed/pre-chance for the complete update and repeats
the isolated cases against the older recorded layout.

[Measurements and source identities](COMBAT_BUDGET_RESULTS.json) include
the sample counts, means, percentiles, pool fixtures and archive identities.
Percentiles select the sorted observation at floor((count - 1) * fraction).
These are emulator measurements. The package smoke test was skipped.
