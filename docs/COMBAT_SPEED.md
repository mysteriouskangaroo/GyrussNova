# Formation speed and combat timing

[Enemy update measurements](ACTOR_TIMING.md) cover the latest movement, animation and firing changes.

[Frame budget and slot trials](COMBAT_BUDGET.md) cover the later settings cache, shot arithmetic and Chance update.

[Accelerated entry measurements](ENTRY_STEPS.md) cover the subsequent
optimization for workbooks with movement rates above 100%.

Nova keeps the original board clocks. A faster flight path can cost the same
CPU time as a slower one. The original Z80 routine at 4F37 looks up the two
components of a movement vector once, adds each component twice, then stores
the result. That calculation runs once per regular entry update. The route
determines when to change direction. Neither changing the vector nor shortening
a route timer requires another pass through drawing, enemy decisions or collision.

## What happened to fast Neptune

The source-built canonical program starts at Neptune with two warps remaining.
Its first Neptune with three warps remaining comes after Earth's chance stage.
These are zero-based indices in the original 960B cycle. The vector pointer
table is at 37B9 and the group pointer table is at 5152.

| Original regular wave | Index | First group | Vector | First vector word |
| --- | --- | --- | --- | --- |
| Opening Neptune | 0, 1 | 5212 | 4FD2 | 281 |
| Earth | 19, 20, 21 | 5622 | 50D2 | 435 |
| Returning Neptune, three warps | 23 | 570E | 50D2 | 435 |

The first Neptune route changes from 00 to 2E and the initial segment lasts
31 updates on the returning route versus 48 on the opening route. The sample
ratio is about 1.55. Pixel velocity depends on angle, radius and projection.
There is no special two-times update loop here.

Nova's [three-warp change](THREE_WARP_FORMATIONS.md) reused the opening
Neptune family for its regular Neptune slots. It lost the separate returning
Neptune entry. The Earth family still uses the fast native vector, expanded
at 9D80. When Loop 2 random formations are enabled, each entering actor keeps
its source selector in IX+4. A planet can get groups from other planets.
This optimization leaves that selection, launch spacing and the workbook intact.

## Work removed

* Python checks all eleven packed profiles. If Entry, Enemy and Bonus are
  100% throughout, the generated frame, actor and fire policies capture the
  real frame once and bypass fractional scheduling, repeated movement checks
  and intermediate-tick handling. Fire has its own bits. Any accelerated
  movement row selects the general scheduler for the entire build.
* The native build uses the original two-add, single-store vector calculation
  for regular entry. Assembly validation checks it against the canonical
  source build. Chance, autonomous and diagnostic paths remain separate.
* The firing test uses the shared low-nibble rule directly. Only a mismatch
  of 04 needs the profile mask. On the Loop 2 trace, 1,358 of 21,523 attempts
  needed that lookup. The same phases remain eligible.
* Bullet updates share the frame's art phase. The star quota skips the shot
  scan once 16 other objects already force zero stars. Otherwise it follows
  actual pressure so lightly loaded scenes keep their stars.
* A stage transition saves empty parked records directly after clearing them.
  Death still checks all 36 records. Travel star setup keeps the same random
  draws and skips occupied slots.

## Stock-clock measurements

The [results](COMBAT_SPEED_RESULTS.json) cover the local source-built archive.
The preserved [baseline](LOOP2_SLOWDOWN_RESULTS.json) and new Loop 2 runs
each used 15,000 video frames at difficulty 8 with the same scripted inputs.
Changes to instruction timing affect the Z80 refresh register and random
outcomes. The runs sample different encounters. Use the matched fixtures for
per-routine comparisons.

| Start | Regular updates | Above 16.5000165 ms | Peak ms | Nested entries |
| --- | ---: | ---: | ---: | ---: |
| Stage 25 before | 12,072 | 80 | 18.057 | 2 |
| Stage 25 after | 12,269 | 5 | 18.145 | 0 |
| Stage 1 after | 12,169 | 1 | 16.848 | 0 |
| Stage 73 after | 12,285 | 1 | 16.806 | 0 |

The regular counts exclude nested updates and their parents. The full Stage
25 observer counted six late interrupts across all states. Four of the five
late regular updates had both a beam and entering enemies. The slowest had
eight entering enemies, nine movers total, five bullets and an asteroid,
with no active beam. Enemy work took 8.96 ms and collision took 1.24 ms.
Function timers can overlap. The beam adds pressure and remains animated.

At identical inputs, regular actor work at A6BB averaged 527.28 microseconds
before and 345.32 after, a 34.5% reduction. This measures one actor, excluding
batch setup. All 768 actor cases matched. Additional comparisons cover 1,536
vector cases, 96 actor batches, 32 bullet batches, both players' parked saves,
travel star and random state, and 41 star quotas. The movement suite passed
179 paths and 1,111,131 checks. Progression, hazard and fire, encounter tuning,
capacity, collision, pool scan and both Mars lives scenarios passed.

Timing remains outside the required limit. The separate raster audit flagged
three potentially visible gameplay sprite tails, none in the added movers
or bullets, plus twelve native death-effect tails. Developer jumps completed
with zero resets or logic errors, but exceeded the time limit at 16.502 ms
(previously 17.202 ms). The older copyright range assertion and score guard
mutation at 1633 also fail on the preserved baseline. No hardware approval,
installation, export or routine package smoke test was performed.

## Build limits

Edit [slots.json](../src/gyruss-nova/asm/capacity/slots.json) before building.
The defaults are 12 ordinary movers and 10 enemy bullets. Valid ranges are
10 through 12 and 1 through 10 respectively. The ten native formation slots
stay available. The asteroid has a separate fixed record. Storage stays fixed.
The compiler shortens the active ranges and generates the matching renderer
walk. It retains the three private view copies and the death and cleanup paths.

The workbook import checks all eleven rows, including columns I through L
and N, before replacing progression data. It lists offending cell addresses.
The legacy value 13 means 12 ordinary movers only with the full pool. Set
the workbook bullet cap to zero to disable admission for a loop. In a
separate 10/8 trial the default workbook was rejected, then a capped copy
with C15 at 125% passed the general dispatch benchmark and scan tests.

```powershell
./build.ps1 -SkipDeployment -SkipPackageChecks
python tools/test_motion_clock.py
python tools/test_progression.py
python tools/test_pool_scan_trial.py
python tools/profile_motion_budget.py --stage 25 --beam-audit
python tools/profile_object_pools.py --stage 25 --raster
```

For a matched benchmark, preserve the prior build's verification.json and
gyruss.7z together before rebuilding and pass their directory to
`python tools/benchmark_native_speed.py --before DIRECTORY`. A native-only
package needs a rebuild to test accelerated movement. Data substitution alone
cannot enable the general dispatcher.
