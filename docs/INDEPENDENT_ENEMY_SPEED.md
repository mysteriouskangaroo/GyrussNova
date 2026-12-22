# Independent enemy speed and formation spacing

## Single-pass movement

Set column H to 100, 125 or 150 in each loop. Rebuild after editing.
If any row accelerates attackers, the compiler selects the single-pass
handlers for the whole game. The frame clock still reads each loop's own
speed. Column C controls incoming formation flight. All values of column E support
[single-pass entry flight](FORMATION_FLIGHT.md).

At 125%, attackers travel 1, 1, 1, 2 native increments over four frames.
At 150%, they alternate 1 and 2. The attacker chooses its heading once per
frame. A double move reuses one vector for both fixed-point additions and
writes each coordinate once. The firing schedule sees the real video frame.

* States 2, 3, 5, 9, 10, 11 and 12 share the independent move at 4ECB.
  The curve turns before moving. The sweep turns afterward. Their timers
  and turns scale with distance. Steering sees one position per frame,
  so paths can differ from replaying every intermediate decision.
* Orb approach and orbit (7 and 8) consume the same distance budget.
  The orbit preserves the group rotation selector. Departure (9) can
  change heading on the frame after the current segment runs out.
  Timers stop at zero on an overshoot.
* Entry, exit and landing states 0, 1, 4 and 6 keep their entry dispatch.
  The player, beam, asteroid, enemy bullet travel and slot limits are
  unchanged. The native 100% workbook reproduced both gameplay CPU images.

## Earlier timing before the three-step Chance change

See the [current maximum settings](FORMATION_FLIGHT.md#maximum-settings) for the combined results.

Each pair used two 15,000-frame MAME runs starting at stages 25 and 49,
difficulty 8. Both C and H were 150 in every row. The other settings used
their maxima except for the E value shown and the dense variant, which
used 100% launch spacing and minimum hazard waits. The limit is 16.5000165 ms.
Counts below exclude nested interrupts. Live runs follow different paths,
so the denominator changes. These are diagnostic runs. Each missed the strict deadline check.

| Settings | Regular late before | Regular late after | Regular peak ms before to after | Chance late before to after | Nested entries before to after |
|---|---:|---:|---:|---:|---:|
| E 100 | 683 / 24,603 | 29 / 24,932 | 21.741 to 17.800 | 0 to 0 | 4 to 0 |
| E 175 | 634 / 25,403 | 294 / 25,756 | 21.741 to 20.214 | 8 to 39 | 4 to 2 |
| E 175, dense | 1,337 / 24,844 | 703 / 25,540 | 22.527 to 20.838 | 64 to 49 | 11 to 6 |

The E 100 beam-active sample went from 65 late live updates in 959
to 11 in 1,809. All three stress configurations still missed deadlines.
The E 175 Chance result worsened in the maximum-spacing run. The traces
do not isolate the cause of the difference.

[Per-run measurements](INDEPENDENT_MOVEMENT_TIMING.json) include archive
identifiers and live totals. Reproduce each stage with
`python tools/profile_motion_budget.py --stage 25 --beam-audit` and
`--stage 49` on the corresponding compiled workbook.
`python tools/test_motion_clock.py --independent` checks vector math,
turns, orb transitions, real-frame firing and the actor slots on the
accelerated build.

## Earlier measurements with repeated updates

Keeping scripted entries at native speed helps, but does not make faster independent enemies fit the original hardware frame budget. No tested candidate is approved for deployment. The active workbook, CPU images and installed archive were not changed by these diagnostic settings.

## Attackers and spinning orbs

All four runs below use Entry 100% and Bonus 100%, original CPU clocks, board 73 as the starting point, DIP difficulty 8 and 15,000 live frames. The compiled pool remains 13 movers/10 enemy bullets. Current admission uses the existing workbook; reduced admission clamps center releases to 4, enemy shots to 6 and new center releases during entry to 0. These are admission controls, not shorter compiled scans.

| Enemy speed | Admission | Regular peak, no nested entry | Full regular peak | Over-budget single returns | Chance peak | Nested entries |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 125% | Current workbook | 19.621 ms | 33.674 ms | 121 | 14.870 ms | 2 |
| 125% | Reduced 4/6/0 | 18.800 ms | 18.800 ms | 48 | 15.667 ms | 0 |
| 150% | Current workbook | 21.321 ms | 33.331 ms | 343 | 15.006 ms | 1 |
| 150% | Reduced 4/6/0 | 20.287 ms | 33.198 ms | 161 | 14.950 ms | 3 |

The budget is 16.5000165 ms. All four regular scenarios fail, including their individual returns without nesting. All recorded chance peaks fit in these runs; all eight scenarios recorded zero unexpected resets. That does not establish a safe hardware configuration. Full outer NMI latency can include a nested handler and must not be confused with an individual handler cost.

Enemy speed applies to states 2,3,5,7,8,9,10,11,12: independent attacks, settling/autonomous route follow-through and orb approach/circling/departure. Scripted entry states 0,1,4,6 remain on Entry 100%. This preserves scripted formation paths, but some post-route behavior does accelerate. Chance uses Entry times Bonus, independently of the Enemy setting. Asteroid/beam controllers, enemy bullet travel and the player ship are separate.

The existing geometry fixtures validate whole native updates, including turns/timers, rather than larger movement vectors. These timing runs do not constitute a new complete gameplay/hardware validation. Package smoke checks were skipped as requested.

## Earlier narrower probe

Before including orbs, an isolated source-built prototype accelerated only ordinary center-attack states 3,10,11,12. Orbs and settling remained native. It also failed:

| Enemy speed | Current admission, single peak | Reduced 4/6/0, single peak |
| --- | ---: | ---: |
| 125% | 19.632 ms | 17.849 ms |
| 150% | 20.126 ms | 17.761 ms |

That isolated scope change is research only and has not been applied to the active source. Reproduce it with `python tools/prepare_center_attack_trial.py`; it is superseded as the proposed gameplay scope by the request to include orbs.

## Formation distance: options for discussion

No new distance parameter has been implemented. The existing chance-only Spacing setting already offers 100% and 125%. It changes an actor launch delay to `delay + floor(delay/4)` at 125%, using native 1..91-tick delays. See `NOVA_ENTRY_SPACING` in `src/gyruss-nova/asm/chips/gyrussk_1.asm` and `BONUS_SPACING_CODES` in `tools/progression.py`.

- **Wider launch spacing:** a practical low-cost interpretation of formation distance. Delay successive enemies more while keeping their routes and physical speed native. This changes gaps without adding actor subticks. It may reduce simultaneous occupancy, but fixed scans remain and timing savings must be measured.
- **Separate regular/chance spacing:** extend that launch-delay control so each can be tuned independently by loop. Retain 100% speed initially. Higher spacing can make a formation take longer to finish and can create easier gaps; it does not shorten travel time.
- **Exact geometric separation:** maintaining a particular screen distance on curved routes is a different, more complex feature. Launch delays give separation along the route, not a fixed straight-line pixel gap. Prefer the simpler delay interpretation unless exact distance is required.
- **Faster attackers/orbs only:** functionally supported by the Enemy clock and keeps scripted entries native, but the present 125/150% trials still exceed budget. It needs more optimization or workload changes before release.

Wider spacing can change the rhythm cheaply, but it cannot by itself reproduce faster enemy travel or a shorter bonus stage. A tighter stage schedule or fewer enemies could shorten the stage; either would be a separate gameplay choice. Keep path scale/layout size independent from speed and spacing.

## Evidence and reproduction

Full raw reports, source/archive bindings, cap readbacks, actor/hazard inventory, completed NMI counts and section attribution are in [INDEPENDENT_ENEMY_SPEED_RESULTS.json](INDEPENDENT_ENEMY_SPEED_RESULTS.json). Function timings overlap and must not be added. The gameplay RNG and workload differ between configurations, so these comparisons are not per-object prices.

Run the four current-scope profiles with `python tools/profile_motion_budget.py --stage 73 --entry 100 --enemy 125 --bonus 100` (or Enemy 150%). Add `--center 4 --bullets 6 --entry-center 0` for reduced admission. Run the narrower scope from its isolated project root. The profiler substitutes tuning DATA only; an actual candidate must be assembled and retested before deployment.

The stored peak bullet inventory may include native death-particle reuse. Admission is verified by the effective 6/4 and 6/0 readbacks and entry release audit, not by treating every occupied bullet record as a live shot. Existing 13/10 deployment restrictions remain in force.
