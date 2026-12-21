# Formation launch, beam and sprite timing

See [accelerated formation movement](MOVEMENT_COMPILER.md) for the next
round of timing measurements and the free-slot and firing traces.

These runs continue the [actor timing tests](ACTOR_TIMING.md). The standard
workbook keeps 12 ordinary movers, the dedicated asteroid and 10 enemy shots.
All timing uses the original CPU clocks and the 16.5000165 ms deadline.

## Fixed inputs

The matched test executes both source-built packages on the same inputs.
It compares the resulting gameplay RAM or shared sprite bank at return.
Times below are means in microseconds, rounded to the nearest microsecond.

| Work per call | Cases | Before | After | Saved |
|---|---:|---:|---:|---:|
| Six-member release | 96 | 2405 | 1947 | 458 |
| One moving beam endpoint | 256 | 276 | 255 | 21 |
| Three single or paired volleys | 64 | 573 | 566 | 7 |
| Extra sprite transfer including the last native byte | 2 | 461 | 388 | 73 |

* The Python build already packs the two spacing selectors for each loop.
  The release loop now reads that table once per group and keeps the selector
  in C. Each member still applies it to its own wait. The secondary path uses
  the existing 80 hex marker to resolve its own spacing. The test counts
  six table reads before and one after for every six-member group.
* The endpoint draws the final color once. It keeps the previous radius at
  IX+3 for the next step. A discarded first attempt stored the arithmetic
  low byte there and failed 254 of 256 matched inputs. The corrected build
  matches all 256. The sweep, endpoint count, death and collision paths remain.
* Single and paired shots share a facing update. The space this freed holds
  16 consecutive LDI instructions. Assembly selects the first instruction
  from the configured shot count. The 312-byte primary transfer keeps its
  counted loops. The additional views still use two segments with the gap
  untouched. Both banks passed with 8, 9 and 10 shots in separate builds.

These are local costs. Releases occur intermittently, so their savings
cannot be counted on every update.

## Two experiments left out

Checking the next three parked statuses after finding an empty record
saved 738 cycles on an empty ring and 236 on one captured ring. It added
654 cycles on the mixed fixture and 108 on a full ring. Its final AF also
differed. The final build restores the prior scan. All 34 comparisons
against the previous update and 33 historical cases passed.

A diagnostic MAME read tap shifted the fractional entry clock by half a
tick for alternating native slots in regular state 1. It adjusted the
tick count and starting virtual phase together. The experiment charged
no extra CPU time for scheduling and left private slots alone. It moved
individual members on different real frames, which can change alignment
and collision opportunities. At 150% it recorded 439 late regular updates
out of 12,554, up from 333 of 12,780. At 125% it recorded 143 of 12,747,
down from 235 of 12,660. The final builds retain the synchronized clock.

## Full combat runs

Each headless MAME run used difficulty 8 and 15,000 video frames. The stage
is the starting point of the run. The two accelerated runs use copied
workbooks with the same settings as the preceding actor tests. Movement
for independent attackers remains at 100%. The earlier timing observer
started its bullet-launch PC window one byte late. The current observer
counts the activation write at 2CF7 with PC at 2CFB. The earlier runs
supply timing comparisons only.

| Start | Entry rate | Late regular / total | Regular peak ms | Late Chance / total | Nested |
|---|---:|---:|---:|---:|---:|
| 25 before | 100% | 3 / 12413 | 17.516 | 0 / 1684 | 0 |
| 25 | 100% | 0 / 12191 | 15.981 | 0 / 1909 | 0 |
| 27 | 100% | 0 / 12226 | 16.188 | 0 / 1874 | 0 |
| 49 | 100% | 0 / 12020 | 16.291 | 0 / 2080 | 0 |
| 25 before | 150% | 333 / 12780 | 19.650 | 19 / 964 | 4 |
| 25 | 150% | 350 / 12713 | 20.625 | 17 / 1018 | 1 |
| 49 before | 125% | 235 / 12660 | 20.693 | 5 / 1198 | 2 |
| 49 | 125% | 208 / 12519 | 19.618 | 0 / 1373 | 0 |

All three standard scenarios passed. They recorded 36,437 regular updates
and 5,863 Chance updates with zero misses and no nested interrupts.
The largest observed interrupt across all game states took 16.428 ms,
leaving only 0.072 ms. The three standard tours observed 712 launches.
Across all five new tours there were no invalid aim targets, out-of-range
shot speeds or unexpected resets.

The table uses completed single updates. Interrupted parents are excluded.
An inner interrupt can still appear in the single-update figures. The
[measurements](COMBAT_PASS_RESULTS.json) include the longer timings and
package identities. Refresh-based randomness changes the encounters across
builds. For example, at stage 25 with standard movement the 95th percentile
with the beam active rose from 14.249 to 14.418 ms even as the worst
regular update improved. The matched inputs isolate the routine costs.

At 150% the worst uninterrupted regular update spent 11.46 ms on enemies, including
9.57 ms on routed actors and 1.85 ms on parked enemies. Collision checks
took another 2.34 ms. The expensive case remains several actors moving on
the same update. The 150% run had more late updates than its predecessor.
At 125% the peak fell by 1.08 ms, but 208 regular updates still ran late.
Keep the timing and deployment block in place.

## Reproduction

Build with `./build.ps1 -SkipDeployment -SkipPackageChecks`. For the paired
test use `python tools/test_matched_combat.py --before src/gyruss-nova/build/combat-speed/five-before`.
The preserved local directory contains the preceding source build's
verification file and complete archive. For the full runs use
`python tools/profile_motion_budget.py --stage 25 --beam-audit` and change
the starting stage to 27 or 49. Use the isolated accelerated settings in
[the preceding tests](ACTOR_TIMING.md) for the two speed trials.
No deployment, package smoke test or physical hardware test was performed.
