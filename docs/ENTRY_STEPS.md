# Faster formation entry

The workbook still controls speed. Setting **Incoming group speed** to 125 or
150 and rebuilding enables this optimization automatically. The chance rate
is still the product of Entry and Bonus. No worksheet, route, formation pool,
beam, star count, enemy cap or CPU clock changes are required.

## Matching the original movement

The Z80 already applies a regular entry vector twice per logical movement step.
A chance step applies it once. A larger distance can therefore use one direction
lookup followed by several inexpensive additions. For example, on a 150% regular
entry, a straight segment alternates between two and four additions per video frame.
It consumes one or two route ticks respectively. The end of each segment stays
at its original location, including fractional positions and wraparound.

Python generates the 12 exact Entry and Bonus rates in sixteenths of a step.
At 125% the regular rate is 20. At 150% with 175% Bonus the chance rate is 42.
Each frame carries the fractional remainder forward. Each actor keeps its own
remaining route time, so a turn after an odd number of steps still lands on the
right frame. This avoids rounding each segment independently or storing
another copy of every route and direction table.

On boards with accelerated movement, the engine checks whether it can combine
the current two or three steps. A normal entering enemy with a live player,
enough time left on the same heading and no intermediate animation refresh
gets one movement call at 4F16. The engine subtracts the full elapsed time once,
reuses the angle and radius increments, and reaches 26E2 on the final phase.
The position bytes still receive the native fixed-point additions. The savings
come from avoiding repeated actor decisions, vector lookup and intermediate
drawing. The original 4EC5 diagnostic, 4F37 arithmetic and warning predictor
remain intact. The queue timer reset moved from 1F02 to 335D to make room.

A direction change, launch, transition, intermediate sprite refresh or special
state still runs the individual steps. Autonomous AI continues to see every
turn. The regular fire gate sees one real frame. Chance fire remains disabled.
The previously optimized all-100% workbook continues to use its native path.
A mixed workbook also retains the shortcut on its unaccelerated boards.

## Reproduction and results

The [measurement record](ENTRY_STEP_RESULTS.json) compares the source build
before this change with the updated engine. The two accelerated builds used
the same settings in isolated workbook copies. Starting at row 5, the tuples
in columns C, E and F repeat every three rows as (100, 100, 100),
(150, 175, 150), (125, 150, 125). Column F specifies bonus launch spacing.
All other columns, including the Enemy rate, kept the working workbook's values.

The identical-input benchmark covers six planet selectors, both art modes,
32 frame phases, regular and chance entry and three rate pairs. All 2,304
actor and view results agreed. Across those cases, 660 two-step updates and
156 three-step updates used a single vector lookup. The test also checks the
real firing phase, chance veto, timer consumption and restored frame state.

| Actor workload | Before, ?s | After, ?s |
| --- | ---: | ---: |
| Regular 100% in mixed build | 429 | 421 |
| Regular 125% | 626 | 574 |
| Regular 150% | 729 | 625 |
| Chance 125% ? 150%, normal art | 575 | 445 |
| Chance 150% ? 175%, normal art | 786 | 604 |
| Chance 150% ? 175%, alternate art | 885 | 706 |

Times cover one actor at A6BB. Live measurements use original clocks,
difficulty 8, 15,000 video frames per run and a 16.5000165 ms deadline.
The script uses the developer stage selector. Game randomness can differ
when instruction timing changes. Absolute counts describe these runs.

| Start | Late regular updates | Late chance updates | Nested interrupts |
| --- | ---: | ---: | ---: |
| Stage 25, 150% Entry | 550 ? 484 | 159 ? 57 | 1 ? 6 |
| Stage 49, 125% Entry | 359 ? 316 | 70 ? 6 | 3 ? 1 |

The late counts exclude nested updates and their parents. The 150% stress
run still peaked above 22 ms. The current all-100% workbook produced five
late regular updates and zero nested interrupts starting at stage 25.
All live runs had zero unexpected resets. The hardware timing limit remains
unsatisfied. No install, export, routine package smoke or hardware test was
performed.

To reproduce the comparison, preserve verification.json and gyruss.7z from
an earlier accelerated build together in a directory. Build the same workbook
with the updated sources and run the following commands.

```powershell
./build.ps1 -SkipDeployment -SkipPackageChecks
python tools/benchmark_native_speed.py --before DIRECTORY
python tools/test_motion_clock.py
python tools/test_progression.py
python tools/test_collision_motion.py
python tools/test_hazard_warning_fire.py
python tools/profile_motion_budget.py --stage 25 --beam-audit
python tools/profile_motion_budget.py --stage 49 --beam-audit
```

Use an accelerated workbook for both packages to exercise the combined
updates. The all-native build intentionally omits the accelerated dispatcher.
