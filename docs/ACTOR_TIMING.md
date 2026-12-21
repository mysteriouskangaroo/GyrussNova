# Enemy movement and firing costs

See the [next timing pass](COMBAT_PASS.md) for the newer standard and accelerated builds.

The workbook still enables 12 ordinary movers, a separate converter and
10 enemy shots. The current build uses 100% movement on all boards. The
two accelerated trials use the same isolated workbook settings as the
[preceding slot trials](COMBAT_BUDGET.md). The 16.5000165 ms deadline still
fails. Keep deployment blocked.

## Results at the original CPU clocks

Each row is a difficulty 8 MAME tour starting at the indicated stage.
The regular and Chance columns count updates over budget. Peak times are
for regular updates. Nested entries are counted separately. The existing
profiler excludes interrupted parents from the single-update figures.
Its single-update totals can still include the inner interrupt.

| Start and speed | Regular late / total | Regular peak ms | Chance late / total | Nested entries |
|---|---:|---:|---:|---:|
| 25 standard before | 3 / 12107 | 17.082 | 0 / 1990 | 0 |
| 25 standard after | 3 / 12413 | 17.516 | 0 / 1684 | 0 |
| 25 at 150% before | 399 / 12669 | 20.490 | 56 / 973 | 2 |
| 25 at 150% after | 333 / 12780 | 19.650 | 19 / 964 | 4 |
| 49 at 125% before | 256 / 12674 | 21.629 | 1 / 1169 | 0 |
| 49 at 125% after | 235 / 12660 | 20.693 | 5 / 1198 | 2 |

The longest regular updates including interruptions reached 32.021 ms
and 48.839 ms in the two accelerated runs. There were no unexpected resets,
invalid shot speeds or invalid aim targets. The standard raster audit found
no queue tails across 25,834 builds. An earlier intermediate build had zero
late regular updates on one stage 25 tour. That result did not carry over
to the final package.

Mean live combat time changed from 11.571 to 11.015 ms at standard speed,
12.187 to 11.949 ms at 150%, and 12.291 to 12.008 ms at 125%. At standard
speed, with the beam present, the 95th percentile went from 14.665 to
14.249 ms. Live combat uses state 7, ship FF, outer depth 1 and no nesting.
Each build follows its own encounters because instruction timing affects
sampled randomness. Use the matched inputs below to compare specific work.

## Matched inputs

These timings cover one actor at A6BB. The accelerated fixture schedules two
entry ticks, one independent tick and all eight slot phases. Each row uses
64 samples. The comparison covers the actor, both sprite pieces, the parked
record and view, the real firing phase and number of opportunities.

| Work | Before microseconds | After microseconds | Reduction |
|---|---:|---:|---:|
| Starting a segment | 1076 | 850 | 21% |
| Changing direction between ticks | 1077 | 947 | 12% |
| Returning to the ring | 1214 | 1025 | 16% |
| Approaching a landing | 1195 | 989 | 17% |
| Independent movement at 100% | 401 | 357 | 11% |
| Continuing straight | 726 | 714 | 2% |

There are tradeoffs. In a mixed workbook the wrapper selects a clock per
actor. A 100% regular straight entry on a wholly unaccelerated board in that
mixed build increased from 418 to 474 microseconds. The all-100% workbook
keeps the native dispatcher. Its regular straight fixture rose from 342 to
344 microseconds. The accelerated Chance cases varied slightly in either
direction.

Of 4096 matched shot initializations, 4023 repeated the previous velocity.
These averaged 2519 cycles before and 2210 after. Changing the velocity
cost 2877 cycles before and 2988 after on average. Worst setup rose from
3204 to 3308 cycles. The same variable speed and aim bounds still apply.

## Implementation and checks

* The clock wrapper dispatches directly when a single requested tick already
  matches the frame. State 6 samples the slot phase once for animation and
  steering, keeps the ring destination across the bearing calculation and
  reuses the identity when landing. The paired return path bypasses the
  first dispatch only when that tick cannot steer, land, paint or fire.
* The entry path consumes a pending segment through 26EF once. It combines
  movement within a heading and splits at a turn or a required paint. The
  split path draws at the correct intermediate coordinates. A terminal
  segment completes its current tick before dispatching the new state.
* Two radius bands contained identical pairs of heading rows. Sharing
  these rows made 192 bytes available inside the existing chip. The builder
  checks the regular and alternate table results against the source-built
  canonical image for every radius, heading and orientation. Parked poses
  at 3D31 stay fixed.
* The retired record bytes 9E3C..3E and 9E4C..4E hold two products keyed
  by both inputs. They cache the cone and velocity factors on first use.
  The unpredictable part of aiming and speed remains per shot. Zero
  coefficients bypass the cache. Changing either input recomputes its result.
* The motion clock tests passed all 179 standard and 513 accelerated paths.
  The background fixture now validates the installed encounter code against
  each package's own bootstrap page and rejects writes to it. The death
  fixture keeps that page intact and uses the designated fixture stack and
  return stub. All 72 death and player-switch cases passed.

See [measurements and build identities](ACTOR_TIMING_RESULTS.json).
Rebuild with -SkipDeployment -SkipPackageChecks, then use the stage 25 and
49 commands and workbook copies in the preceding report. Run
tools/benchmark_native_speed.py --before with the corresponding preserved
archive directory (combat-speed/actor-before or combat-speed/scaled-before
under the Nova build output). Run tools/test_shot_arithmetic.py --before
with actor-before. Run tools/test_motion_clock.py on each actual build.
The local package smoke test was skipped. No deployment or hardware
validation was performed.
