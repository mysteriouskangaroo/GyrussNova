# Thirteen moving slots and ten enemy bullets

The measurements below bind to the original13/10 candidate. The current source
adds [working per-loop density controls](PROGRESSION_TUNING.md#density-control-api)
inside the same helper allocation; its separate package/results are recorded in
[DENSITY_TUNING_RESULTS.json](DENSITY_TUNING_RESULTS.json).

This candidate reduces the previous15/12 engine to13 moving records and10 enemy
bullets while retaining adaptive combat stars. It uses the same mapped RAM,
original CPU clocks, populated ROM chips, sprite hardware and integrity checks.
It remains a local experiment; installation and physical release are blocked.

## Actual processing changes

All extra-actor scheduling, movement, single/paired player-shot collisions,
ship collisions and death-wait scans now process three private records.
Enemy bullet updates, ship hit tests, star-pressure counts and Konami conversion
process ten bullets. The actual shared-output copy shrinks from88 to64 bytes,
using two segments. This is different from the earlier13-admission experiment,
which retained full15-mover/12-bullet processing costs.

| Resource | Active allocation | Unchanged ownership |
| -------- | ----------------- | ------------------- |
| Native routed movers | Ten, `9010..90A0` record starts | Entries, attackers, orbs and asteroid keep their native special ownership |
| Extra ordinary attackers | Three, `9E00..9E2F` | Transfer from the existing36 ordinary identities |
| Extra paired views | Three, `9E80..9E97` | Copied to each shared bank at `01B0..01C7` |
| Enemy shot records | Ten, starts `9330..93C0` | Same native16-byte strides; embedded globals remain intact |
| Enemy shot views | Ten, `9E50..9E77` | Copied to shared `0180..01A7` |
| Player fire | Three native single/paired volleys | Unchanged |
| Helper payload | 512 bytes | Same board-CPU bootstrap and RAM ownership |

The two retired actors, two retired bullets and their views remain reserved.
Their storage is cleared during cleanup, but no active update, collision,
render or copy pass processes them. Shared gap`01A8..01AF` stays uncopied and
unconverted. The converter explicitly skips it on both live and death paths.
`CAP_COHORT` moved from9AF0 to9AF6 so both copies fit in the same payload space.

Stage firing allowance remains `ceil(native allowance * 1.5)`, now clamped to10;
the existing population cap`3 * (37 - population)` still applies. Smaller-stage
allowances, firing gates, cooldowns, spread and bullet velocities are unchanged.
Ten is a pool ceiling, not a promise of ten simultaneous bullets on every board.

## Verification

Assembly, exact chip sizes/layout, native integrity checks and exact-package
MAME startup smoke pass. All40,465 focused checks pass, including every active
extra actor/bullet, both shared banks,1,584 native-versus-relocated geometry
cases,308 star-density/bank cases, retired-slot exclusion, copy-gap canaries,
cleanup, score/code preservation and warm reset. The five capacity unit tests
and eighteen build unit tests also pass.

Both live runs use difficulty8, the native255-lives DIP and the original CPU
clocks. Together they cover30,241 frames, actual deaths, chance stages, native
round-check returns and all five star quotas.

| Observation | Natural start | Developer start at board17 |
| ----------- | ------------- | -------------------------- |
| Frames | 15,000 | 15,241 |
| Largest active-gameplay NMI | 17.050130 ms | 16.787760 ms |
| Largest NMI including game start | 17.285807 ms | 17.285807 ms |
| NMI returns over16.5000165ms | 29 | 2 |
| Nested NMI entries | 0 | 0 |
| Occupied movers observed | 13 | 13 |
| Live enemy bullets observed | 10 | 10 |
| Raw sprite queue tails / clipped gameplay pieces | 0 / 0 | 0 / 0 |
| Unexpected resets | 0 | 0 |
| Player deaths | 3 | 12 |
| Native round-check returns | 4 | 3 |

The natural scenario reports five stage advances. The late scenario reports
four advances including its developer jump, so it is not four natural clears.
Both meet their progression/death/aim/speed/count assertions; both overall
scenarios fail because NMI timing exceeds the unchanged deadline. The common
17.285807ms peak occurs at game start, frame641; it is separate from the active
gameplay maxima above. The lowest observed stack address is9FCA, with no writes
to the star helper after bootstrap.

The previous adaptive-star15/12 tests reached18.532878ms (natural) and19.206706ms
(late), with398/480 over-budget returns and nested NMIs.13/10 is substantially
closer and has no observed clipping, but its17.050130ms active peak still exceeds
the deadline by0.550114ms (about3.3%). Different counts and legal refresh-register
speed samples change subsequent play; this is scenario evidence, not a controlled
per-enemy marginal-cost measurement or a guarantee for untested loops.

**Timing still fails.** Keep deployment/release blocked. Local playtesting is
available, but this candidate is not validated to burn for an original board.

Results and exact package/script bindings are recorded in
[THIRTEEN_TEN_RESULTS.json](THIRTEEN_TEN_RESULTS.json).

Reproduce locally:

```powershell
.\build.ps1 -SkipDeployment
python -m unittest discover -s tests -p test_capacity.py
python -m unittest discover -s tests -p test_build.py
python tools/test_capacity.py
python tools/profile_object_pools.py --raster
python tools/profile_object_pools.py --stage 17 --raster
```

The profiles record measurements even when a scenario fails; inspect the report,
not just the process exit code. Focused fixtures seed mapped RAM/registers and
are separate from live input-driven timing/raster observation. Neither replaces
upper-loop coverage, interactive gameplay or physical-board timing review.

The previous final15/12 package, source and reports are preserved locally in
`src/gyruss-nova/build/before-13-10/`; its committed results remain in
[ADAPTIVE_COMBAT_STARS_RESULTS.json](ADAPTIVE_COMBAT_STARS_RESULTS.json).

Play this candidate with `.\tools\Start-Mame.ps1`; add `-Stage 17` for the
late-wave starting point.
The normal installed MAME archive is unchanged.


The complete relative progression ramp is now applied in the local source
build. See [Progression tuning](PROGRESSION_TUNING.md) and its
[bound results](RELATIVE_PROGRESSION_RESULTS.json). Those90,000-frame runs
still fail timing and find gameplay clipping in two upper-loop scenarios.
The earlier no-clipping/no-nested density-only tours are historical evidence;
they do not approve the current ramp. Installation and hardware export remain
blocked, and the installed archive has not been overwritten.
