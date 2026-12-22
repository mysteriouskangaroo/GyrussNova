# Formation speed on the original CPU clocks

In **Tuning**, column C sets incoming speed and H sets independent
attacker speed. Each supports 100, 125 and 150 across the eleven rows.
Column D sets launch spacing. Setting C and D to 150 keeps roughly the
original launch interval while each enemy flies faster.

The build report records the dispatch mode in
`capacity_trial.actor_dispatch`. The adjacent `single_pass_independent`
flag is true when any H exceeds 100. See [independent movement](INDEPENDENT_ENEMY_SPEED.md)
for the handling of turns, orbs and firing.

| Workbook | Dispatch | Effect |
|---|---|---|
| C, E and H all 100 | `native` | Original optimized 100% build |
| Some C or H above 100, all E 100 | `formation` | Single-pass flight and independent dispatch |
| Any E above 100 | `general` | Multiplied Chance clock and general entry dispatch. Accelerated independent combat still uses one pass. |

## How it works

The [original Earth and returning Neptune formations](COMBAT_SPEED.md)
cover more distance with one vector calculation. Nova uses the same idea
with the existing direction tables. It keeps the fractional clock so the
same code can drive every formation and speed. At 125% the distance
pattern is 1, 1, 1, 2 native steps. At 150% it is 1, 2. The original
game used fixed stage-specific vectors, so its movement was more uniform.

* Once per frame, 4F80 publishes the distance in native steps. The
  launch countdown at 27E0 subtracts the whole amount. When the wait
  ends halfway through a double step, the remaining step starts flight.
* A6BB handles live FF actors in states 0 and 1. A straight flight
  subtracts the distance from the segment timer, looks up one vector
  and writes each coordinate once. A regular step uses two fixed-point
  additions per axis and a double uses four. Chance uses one or two.
* At a turn halfway through a frame, the first vector reaches the turn,
  then 26D5 reads the next heading and finishes the distance. Rounding
  each segment separately made one Earth route average 126% at the
  150% setting, so that experiment was discarded.
* A route terminator finishes its own step. The next behavior starts on
  the following video frame. Poses use the real frame, including during
  accelerated flight. With H at 100, independent movement, ring steering, leaving the
  screen after a Chance route, FE startup and player-death behavior keep
  native timing. These differ from applying the general virtual clock
  through a transition or painting at an intermediate position.
* The regular firing schedule at 0BC8 and the projectile helpers at
  3CA9 remain available. No extra enemy, shot or star limits apply.

## Follow-up timing

The [follow-up measurements](FORMATION_TIMING.json) use the same 15,000-frame
MAME runs at difficulty 8 with beam tracing. Each run begins at the listed
stage and continues through multiple waves. The deadline is 16.5000165 ms.
The table counts regular updates without nested interrupts. The accelerated
build used a separate copy of the workbook with C repeating 100, 125 and 150
and E and H at 100. The normal build uses the unmodified workbook.

| Start | Incoming | Late before | Late after | New peak ms |
|---|---:|---:|---:|---:|
| 25 | 100% | 0 / 12,175 | 0 / 11,853 | 16.394 |
| 49 | 100% | 0 / 12,158 | 0 / 12,214 | 16.149 |
| 25 | 125% | 1 / 12,363 | 0 / 12,531 | 16.021 |
| 49 | 150% | 5 / 12,617 | 0 / 12,673 | 16.350 |

The formation build retains the shared movement clock and original
group spacing calculation. The all-five trial took 0.041 ms to publish
the frame distance compared with 0.179 ms using the shared clock. It
still missed one deadline on each of the two stage 49 runs. Removing
just the spacing change also produced late frames at 150%. The refresh
register affects encounter selection, so a cheaper helper does not
guarantee a faster worst case in a complete tour.

* The ship collision loop at 596C checks activity and both bounds
  before loading the state. State 1 is still exempt and the first
  eligible overlap still wins. Total collision time varies with play.
* At 23B0, HL scans all 36 activity bytes in order. IX and IY are set
  only for occupied slots. The isolated empty case saves 829 cycles
  (0.270 ms). The fully occupied case costs an extra 647 cycles
  (0.211 ms). The captured mix saves 91 cycles. All 34 cases retain
  game RAM and write order. The caller at 22FC reloads the population
  from RAM. The test checks the new scratch registers separately.
* Clearing activity and view bytes in pairs at 0E43 reduced wave cleanup
  from 1.691 to 1.425 ms. It still clears 61 records and both view banks.

These runs measure a finite sample of gameplay. Hardware and deployment
restrictions remain in place. Reproduce with
`python tools/profile_motion_budget.py --stage 25 --beam-audit`
and repeat with stage 49 for each build. The earlier measurements
below predate this pass.

## Initial single-pass measurements

The [results](FORMATION_FLIGHT_RESULTS.json) cover local source-built
packages. The test workbook repeated 100, 125, 150 in C starting at row 5.
E and H stayed at 100. The regular gaps for the first three loops were
100, 125 and 150. Both builds used 12 ordinary enemy slots, one dedicated
asteroid and 10 shot slots. The working spreadsheet was left unchanged.

On 32 matched frame phases with all 12 ordinary actors on a straight path,
the following mean times measure the entire actor batch in milliseconds.
They exclude the rest of the frame.

| Incoming | Previous | Single pass |
|---|---:|---:|
| 100% | 6.011 | 4.960 |
| 125% | 6.590 | 4.988 |
| 150% | 6.861 | 5.022 |

The gameplay observer ran 15,000 video frames at difficulty 8 per start,
with the original clocks, beam tracing and a 16.5000165 ms deadline.
Counts cover uninterrupted regular updates. Nested entries and their
parents are excluded. Encounters can change with instruction timing.

| Start | Incoming | Previous late / observed | Single pass late / observed | Single pass peak ms |
|---|---:|---:|---:|---:|
| 1 | 100% | No matching baseline tour | 0 / 12,188 | 16.136 |
| 25 | 125% | 79 / 12,473 | 1 / 12,363 | 16.690 |
| 49 | 150% | 150 / 12,510 | 5 / 12,617 | 17.613 |

All three single-pass tours had zero nested interrupts, late Chance updates
and unexpected resets. The only late 125% update included a wave change.
The slowest 150% update included a group allocation. Both accelerated runs
still missed the deadline. The timing and deployment restriction remains.

The mixed package passed all 513 replay cases with 86,055 samples and
168 dedicated launch-delay cases. The live warning observer counted 202
arrivals in a separate difficulty 1 run. The accelerated tours above used
difficulty 8. All 816 rotation and reflection traces matched. Both CPU
images in the working 100% build and the general-clock comparison were
byte-identical to their respective source-built predecessors.

To reproduce, build each isolated workbook with
`./build.ps1 -SkipDeployment -SkipPackageChecks`. Run
`python tools/benchmark_pool_costs.py --current` and
`python tools/profile_motion_budget.py --stage 25 --beam-audit` with
each listed starting stage. Run `python tools/test_motion_clock.py`
both without options and with `--flight-waits` on the mixed package.
The motion-clock replay compares all 24
actor and view bytes with the native handlers using the formation
timing rules described above. The replay and the live frame test
measure different things.
