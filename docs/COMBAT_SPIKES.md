# Combat update timing

The deadline at 60.606 Hz is 16.5000165 ms. All times use the original
clocks in headless MAME. These runs do not clear the timing or deployment
block.

## Three-trip timing check

Run `python tools/test_loop_timing.py`. It plays four formation groups on
each of the 72 boards with alternating turns and repeated fire. The limit
remains 16.5000165 ms per update. The report in
`src/gyruss-nova/build/loop-timing/report.json` now includes the frame,
new enemy shots and time by routine for each board's peak combat update.
Timings come from emulated elapsed time. Host timeouts are separate.

The three-trip workbook produced one late update in 101,746 samples.
The peak on board 71 occurred at test frame 35,971. The update included
8.283 ms of enemy updates and 0.772 ms of beam work. The strict timing
check failed at the original 16.50 ms limit.

| Trip | Stages | Samples | Late | Peak |
| --- | --- | ---: | ---: | ---: |
| 1 | 1-24 | 33,233 | 0 | 16.454 ms |
| 2 | 25-48 | 32,953 | 0 | 16.478 ms |
| 3 | 49-72 | 35,560 | 1 | 16.993 ms |

## Historical four-trip measurements

| Loop | Earlier late / updates | Earlier peak | Revised late / updates | Revised peak |
| --- | ---: | ---: | ---: | ---: |
| 1 | 1 / 33,008 | 16.728 ms | 0 / 32,739 | 15.833 ms |
| 2 | 3 / 35,651 | 16.763 ms | 0 / 34,240 | 16.421 ms |
| 3 | 8 / 35,317 | 16.967 ms | 0 / 35,541 | 16.368 ms |
| 4 | 2 / 35,971 | 16.861 ms | 1 / 36,319 | 16.535 ms |

The earlier source-built ZIP starts with digest `f6f61f331420` and the
revised ZIP with `85dee0fa9b70`. Different instruction sequences change
the refresh-register samples used for randomness. These are two runs of
the same controls and settings. Individual encounters can differ.

The strict check still fails. Board 95 ran 35.47 microseconds late at
frame 36,254 of the fourth run. Enemy updates including a new shot took
8.244 ms, asteroid handling 0.992 ms and collision handling 0.907 ms.
The separate 24-board no-fire walk covered all 48 formation types and
140 entrance crossings. It peaked at 15.613 ms with no overruns.

The matching actor benchmark compared 448 updates. Independent movement
averaged 296.59 microseconds before and 278.03 after. Landing and return
also saved 18.55 microseconds per actor. The queued descriptor now expands
during foreground prediction, with an immediate fallback. The engine
also reuses the sprite-copy burst, skips unused center-view arithmetic
and checks volleys once across both pools during a contact scan.

## Earlier changes

* Shot setup counts groups of eight divisors in B, then scales once. The
  final failed subtraction, low fraction and speed limits stay intact.
* Player shots check the displayed angle first. Ship contact checks radius
  first. A geometric match still has to pass the record's activity check.
  Ship contact also rejects incoming state 1. Both searches keep native
  priority, the private suffix and the original first-hit order.
* The parked ring reuses its two offsets for 36 positions. All identities,
  animation phases and effect returns remain in order.
* The asteroid skips padding and indexes the glyph pair directly. Its
  startup integrity calculation still reads 055E through 05DD in order.
  The current loop starts at 4567 and processes two bytes per iteration.
* The star update avoids the shot-count setup when population alone forces
  zero. It clears hidden local and shared pieces using their common low
  address. The visible quota, bank choice and native respawn stay intact.

## Optimization trials before the turn fixes

The [run records](COMBAT_SPIKES_TIMING.json) include the workbook values,
archive identities, per-start peaks and nested interrupts. Each setting
uses two 15,000-frame runs starting at 25 and 49 on difficulty 8 with
`python tools/profile_motion_budget.py --stage 25 --beam-audit` and the
corresponding stage 49 command. No table overrides were used. Both stress
settings use separate workbook copies with rows 5 through 15 set to
the recorded C through U values. Dense uses the shortest wave spacing
and hazard delays. The main workbook and slot limits stayed unchanged.

| Setting | Regular late / updates | Regular peak | Chance late / updates | Chance peak | Nested |
| --- | ---: | ---: | ---: | ---: | ---: |
| Maximum before | 9 / 26,076 | 18.093 ms | 0 / 2,115 | 14.940 ms | 0 |
| Maximum after | 8 / 26,096 | 17.712 ms | 0 / 2,096 | 14.346 ms | 0 |
| Dense before | 57 / 26,206 | 18.145 ms | 0 / 1,936 | 15.958 ms | 1 |
| Dense after | 20 / 26,169 | 17.640 ms | 0 / 2,011 | 15.762 ms | 0 |
| Workbook after | 0 / 24,171 | 15.615 ms | 0 / 4,029 | 12.636 ms | 0 |

The table counts non-nested updates. Including the interrupted update
brings the dense baseline to 58 late out of 26,207 and a peak of
31.293 ms. Three of four new stress runs still exceeded the deadline.
There were no unexpected resets, invalid aims or invalid bullet speeds.
The same settings can yield different encounters because the Z80 refresh
register contributes to random choices. These counts describe the
sampled playthroughs. They cannot establish a guaranteed speedup.

The projectile and shot collision changes alone produced one late
regular update at maximum and 83 in dense play. The full change set
had a lower dense peak and fewer dense misses. All 20 remaining dense
misses overlapped the beam, which was present on 8,814 of 10,142
live combat updates. At the dense peak, enemy processing took 9.195 ms,
including 7.573 ms for routed actors. Timed sections overlap. Beam
presence alone does not establish which work caused a missed deadline.

## Matched checks

* `tools/test_shot_arithmetic.py` tested 6,144 inputs per package.
  Worst setup fell from 3,087 to 2,821 cycles. The 1,024 full-speed
  cases averaged 552.1 and 526.7 microseconds at 3.072 MHz.
* `tools/test_background_update.py` found equal game RAM and ordered
  writes in 34 cases. The captured ring saved 230 cycles, the empty ring
  saved 68, and fully live phases saved 388 to 396. Mixed cases cost
  114 to 122 extra cycles and 36 simultaneous effects cost 292 extra.
* Capacity fixtures covered stale views, angular wrap, the nine-record
  ship prefix and private hit priority. Moving targets, parked hits,
  asteroid volleys and scheduled fire were checked separately.
* Rebuilding both stress configurations after final comments and host
  validation changes reproduced all 12 measured chip images per setting.

## Final package

After the [turn and sound changes](TURN_BOUNDARIES.md), the same measurements
were repeated. See [the final run records](FINAL_COMBAT_TIMING.json). The
counts below include only non-nested updates. Nested interrupts are shown
separately. The earlier results remain above for comparison.

| Final setting | Regular late / updates | Regular peak | Chance late / updates | Chance peak | Nested |
| --- | ---: | ---: | ---: | ---: | ---: |
| Workbook | 0 / 24,317 | 15.692 ms | 0 / 3,883 | 12.545 ms | 0 |
| Maximum | 8 / 26,083 | 18.174 ms | 0 / 2,109 | 15.084 ms | 0 |
| Dense | 52 / 26,235 | 17.985 ms | 0 / 1,912 | 15.305 ms | 0 |

The unchanged workbook passed both runs. All four stress runs still missed
the deadline. The maximum peak exceeded the original baseline peak by
0.08 ms. The dense run had 52 late updates compared with 20 in the
intermediate build. All 52 overlapped the beam. The variation between runs
is a reason to keep the release block in place.
