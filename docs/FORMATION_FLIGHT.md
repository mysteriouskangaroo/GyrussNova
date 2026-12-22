# Formation speed on the original CPU clocks

In **Tuning**, column C sets incoming speed and H sets independent
attacker speed. Each supports 100, 125 and 150 across the eleven rows.
Column D sets launch spacing. Setting C and D to 150 keeps roughly the
original launch interval while each enemy flies faster.

Column E multiplies C on Chance stages. When C is 150 and E is 175,
the result is 262.5% of normal Chance speed. The fractional clock
alternates between two and three native increments, totaling 21 every
eight frames. The build report records the selected code under
`capacity_trial`.

| Workbook | `actor_dispatch` | Effect |
|---|---|---|
| C, E and H all 100 | `native` | Optimized 100% movement |
| Any C or H above 100, all E 100 | `formation` | Up to two flight steps per frame |
| Any E above 100 | `formation` | `single_pass_chance` enables up to three steps and accelerated Chance exits |

The `single_pass_independent` flag is true when any H exceeds 100.
See [independent movement](INDEPENDENT_ENEMY_SPEED.md) for turns and orbs.

## How it works

The [original Earth and returning Neptune formations](COMBAT_SPEED.md)
cover more distance with one vector calculation. Nova keeps the native
vectors and uses the fractional clock at 4F80 to vary the number of
increments. At 125% the distance pattern is 1, 1, 1, 2. At 150% it is 1, 2.

* The launch countdown at 27E0 consumes the wait first. A release can
  leave one or two steps for flight. An initial zero keeps its byte wrap.
* A6BB dispatches each live actor once. On a straight segment, the
  timer loses the whole travel distance. Regular steps take two fixed-point
  additions per axis. Chance steps take one. Chance reuses both increments
  from 4F11 for the rest of the segment and draws only the final pose.
* At a turn inside a frame, the engine advances under the old heading,
  then loads the next segment and spends the remaining distance. A
  terminator gets its own last step. The next behavior starts on the next
  video frame. In a build with accelerated Chance, state 4 at 2978 takes
  the Chance distance on exit and checks retirement once per frame.
* Shot and pose decisions use the video frame. The fast firing schedule at
  0BC8, early aim rejection, multiplication and launch helpers at 3CA9
  stay available at all supported speeds.
* Beam motion multiplies by the three phase bits in pairs and uses the
  same page for color and glyph selection. Player shots read the routed
  angle via BC and fetch the radius only after the angle matches.
  The scan still visits native slots before private slots and preserves
  the radial interval from -15 to +5.

## Maximum settings

The [timing runs](CHANCE_FLIGHT_TIMING.json) used 15,000 frames each
from stages 25 and 49 at difficulty 8, original CPU clocks, 12 ordinary
movers and 10 enemy bullets. The deadline is 16.5000165 ms. The dense
variant used 100% launch spacing and minimum hazard waits. All other
settings were at their maxima in both variants.

| Settings | Regular late before | Regular late after | Chance late before | Chance late after | Regular peak after | Chance peak after |
|---|---:|---:|---:|---:|---:|---:|
| Maximum | 294 / 25,756 | 9 / 26,076 | 39 / 2,108 | 0 / 2,115 | 18.093 ms | 14.940 ms |
| Dense | 703 / 25,540 | 57 / 26,206 | 49 / 1,898 | 0 / 1,936 | 18.145 ms | 15.958 ms |

This table excludes updates interrupted by a nested NMI. Nested entries
fell from two to zero at maximum settings and from six to one in the
dense run. Including the interrupted update, the latter peaked at
31.293 ms. Both configurations missed deadlines. Live encounters can
change with instruction timing, so these runs measure the combined
change over a sample of play. They do not prove a hardware timing bound.

Use isolated copies of the workbook with the C through U values in
the JSON on every row. Build with `./build.ps1 -SkipDeployment -SkipPackageChecks`,
then run `python tools/profile_motion_budget.py --stage 25 --beam-audit`
and repeat at stage 49. `python tools/test_motion_clock.py --chance-turns`
compares 160 launch, route and exit cases against single-step movement
and checks both art modes. The regular flight and independent fixtures
remain available through `--flight-waits` and `--independent`.

## Earlier two-step flight timing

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
