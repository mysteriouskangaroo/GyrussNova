# Projectile creation and firing cost

The previous [firing schedule](FIRE_SCHEDULE.md) run recorded two late
updates in the tour starting at stage 49. A second run of that same
package with more timing probes reproduced the peak at frame 4,783.
The 2.35 ms inside the firing routine covered multiple attempts and
two launches. Of that time, the initializers used 1.27 ms, aiming
used 0.43 ms and the slot search used 0.23 ms excluding initialization.
Speed selection and division are already included in initialization.

## Changes

* Both movement configurations scan the same prefix of bullet records
  in ascending order. Only after a slot is found does the game compute
  the sprite address. For record $9330 + 16i, the low address byte
  divided by four and added to $9E44 gives $9E50 + 4i. A full pool keeps
  the old register bank on return.
* With standard movement, the build uses the space at $3CA9 that
  accelerated builds need for multi-tick movement. The multiplier now
  performs eight shifts and conditional additions without a loop counter.
  The accelerated build retains the compact multiplier.
* At standard speed, the game checks angular distance to the selected
  current or lead target before sampling an offset. For a cone of width
  w, the largest offset is floor(w ? 255 / 256). A distance greater than
  2w is therefore unreachable. The check uses circular distance, skips
  widths where doubling would overflow, and leaves the precise aim test
  in place for every possible shot.
* At 200% spread the maximum offset is max(w ? 1, 0). For the $FE00
  velocity row at 150% speed the random byte is the whole increment.
  At 125% the increment is floor(129x / 256), equal to
  floor((x + bit7(x)) / 2) for every byte x. The carry into the final
  shift preserves the 255 to 128 endpoint. Other settings use the existing
  general calculations. The game still samples each shot separately.

## Matched inputs

The test calls $2C55 in both source-built packages. It checks the
position, fraction, angular direction, both turn intervals, velocity
bounds and restored actor pointers and stack. Mean times in microseconds
include initialization through the return to the fixture.

| Velocity and setting | Cases | Before | After |
|---|---:|---:|---:|
| $FE00 at 125% | 1,024 | 735.99 | 561.87 |
| $FE00 at 150% | 1,024 | 602.69 | 552.10 |
| Repeated base velocity at 133% | 4,023 | 719.34 | 689.67 |
| Changed base velocity at 133% | 73 | 972.15 | 899.41 |

The 125% initializer saved 23.7% on these inputs. The two presets use
the standard workbook's projectile settings for loops 2 and 3. These
percentages describe shot speeds, independent of the movement clocks.

The [schedule test](FIRE_SCHEDULE.md) recorded the same 1,472 launches
and 1,024 poses in 16,384 calls per build. Its centered target is always
in reach. The added range check and general speed path cost about 3.71
microseconds per call in that fixture. On the stage 49 tour, mean time
from the timing gate through the rest of the firing routine fell from
329 to 225 microseconds, including misses. These live averages reflect
different encounters.

## Standard workbook tours

The deadline is 16.5000165 ms. The stage in the first column is the
starting stage of the tour. The timing reports count regular and Chance
updates separately. No nested interrupts were observed.

| Start | Regular updates | Chance updates | Late | Peak regular ms | Beam-active peak ms |
|---|---:|---:|---:|---:|---:|
| 25 | 12,175 | 1,925 | 0 | 15.852 | 15.810 |
| 27 | 12,320 | 1,780 | 0 | 16.460 | 15.593 |
| 49 | 12,158 | 1,942 | 0 | 16.327 | 15.852 |

The separate gameplay tests at difficulties 1, 5 and 8 passed with 13
wave clears, 408 shots and no invalid speeds, invalid targets or resets.

The three timing tours observed 764 launches. They included 6,344 live combat
updates with the beam active at the start or end. The largest update
left about 40 microseconds. Changing instruction counts also changes
refresh-based randomness. The same tour can encounter different enemies
and firing opportunities. Zero late updates in these samples is not
a worst-case guarantee.

## Verification and reproduction

The [measurements](PROJECTILE_TIMING_RESULTS.json) include package
identities and timing counters. The inclusive timers overlap. For
example, shot_scan includes shot_launch on success. The older fire_attempt
counter excludes the shared pose and shot dispatcher.

The encounter tests check every pair of byte operands, all 1,024 shot
occupancy patterns, 11 cone widths across all 256 angular differences,
and the warm reset. They run on standard and [accelerated movement
settings](MOVEMENT_COMPILER.md). The standard build also checks every
sample byte for both optimized speed intervals. The travel test follows
the relocated bullet view at $9E50 and verifies displacement and ticks
to the ship's orbit for 576 cases per package.

Use `./build.ps1 -SkipDeployment -SkipPackageChecks` and preserve a
directory with the previous source build's gyruss.7z and verification
report. The travel test additionally needs a packaged source-built
canonical image. Run the following from the project root.

```powershell
python tools/test_shot_arithmetic.py --before <previous-build-directory>
python tools/test_fire_schedule.py --before <previous-build-directory>
python tools/test_encounter_tuning.py
python tools/test_hazard_warning_fire.py
python tools/test_bullet_travel.py
python tools/test_firepower_gameplay.py --tree gyruss-nova
python tools/profile_motion_budget.py --stage 25 --beam-audit
python tools/profile_motion_budget.py --stage 27 --beam-audit
python tools/profile_motion_budget.py --stage 49 --beam-audit
```

The tours used the standard workbook and original CPU clocks in MAME.
The accelerated checks were focused fixtures. Deployment remains blocked.
No package smoke test, hardware export or physical testing was performed.
