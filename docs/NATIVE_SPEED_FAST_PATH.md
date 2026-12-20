# Native-speed dispatch optimization

Follow-up: the actor-only comparisons and static collision fixtures below did
not cover radial motion of parked center enemies. The user report reproduced
a fixed-radius selector defect before and after this optimization. See
[the hovering collision correction](HOVERING_COLLISION_FIX.md) for the new
full-update/travelling-shot regression and rebuilt package evidence.

The100% movement configuration now avoids the general multi-tick actor wrapper.
It dispatches the same native actor behavior with the real video frame. Enemy
counts, bullet limits, collisions, geometry, launch spacing, warnings, scoring
and user workbook values are preserved. This is a CPU-work reduction rather
than a gameplay speed increase.

## Implementation

SPEED_ACTOR atA6BB tests the packed Entry/Enemy/Bonus bits of9B2D, ignoring the
independent Fire bits. If all three movement settings are100%, it clears the
intermediate-tick flag and tail-dispatches directly. Native frame9400 is already
correct; an extra virtual-clock loop and register saves/restores are unnecessary.
SPEED_FRAME still updates both reference clocks, including their fractions and
phases. Faster settings continue through complete native movement subticks.

The FF/FE/inactive selector occupies16 former padding bytes at0BEC..0BFB.
0BE9's jump to the independent launch-spacing helper1EA0 is unchanged. FF actors
use2540's original behavior table, FE uses252A's startup/orb logic, and inactive
actors return. It never counts an actor twice or skips collision processing.
The same selector is shared by the scaled wrapper to fit its unchanged256-byte
bootstrap page. All existing main/Konami integrity checks and chip sizes remain;
there is no runtime code patching, new RAM, larger EPROM or CPU clock increase.

## Identical-workload measurements

A preserved complete source-built package lives under
`build/native-speed-before/f5d38c744770/`. Its source, verification, CPU outputs
and complete archive were copied before editing. The benchmark executes the
same2,304 declared cases in both archives: six planets, regular/chance, both
art modes,32 real-frame phases, and three movement profiles. All24 actor/view
bytes match, and the real frame/intermediate-tick flag are restored correctly.

| Native100% entry workload | Before | After | Saved per actor |
| --- | ---: | ---: | ---: |
| Regular |607.04us |527.28us |79.75us |
| Chance, normal art |349.85us |297.12us |52.73us |
| Chance, special art |488.69us |435.95us |52.73us |

Ten actors in these identical workloads save about0.80ms regular or0.53ms
chance in their wrapper calls. This is a component measurement, not a guaranteed
whole-frame saving. Real scenes include parked enemies, projectiles, hazards,
sprite conversion, stage changes and other work.

The scaled fallback adds about14.65..23.60us per tested actor because of its
new branch/shared selector. That regression is recorded.125/150% movement still
has no approved hardware configuration; this change targets the current100%
settings and does not claim universal speedup.

## Original-clock live results

Each profile runs15,000 frames with unchanged workbook values, original CPU
clocks, difficulty8 and the existing developer selector for its starting board.
Timing changes affect the native random sampler and subsequent play, so before
and after are different natural workloads. Use the identical benchmark above
to attribute the code saving.

| Starting loop | Single-return overruns before | After | Single-return peak before | After |
| --- | ---: | ---: | ---: | ---: |
|1, board17 |37 /12,281 |24 /12,298 |17.747ms |17.911ms |
|4, board73 |105 /12,274 |39 /12,050 |18.521ms |17.814ms |

Chance peaks fall15.061->14.500ms and16.119->14.895ms in these runs.
Both current runs still fail the16.5000165ms test target. Full outer latency
including nested entries remains above budget; the bound results retain it.
Loop1's worst single return increased slightly despite fewer overruns. Its
slowest frame has about9.09ms in the post-actor section, with no active actor
wrapper work. A second observer run reproduces the same frame and attributes
8.74ms to wave completion, including8.64ms in wave advancement0DBA. Within
that inclusive interval, stage cleanup0E43 takes1.69ms, parked-state save09D2
1.20ms, ring-destination reconstruction0.86ms and early profile setup0.44ms.
These are overlapping routine measurements and must not be added. The next
target is wave-transition bookkeeping and decorative-star setup3AF2 across the
existing travel phase, preserving travel visuals and native integrity checks.
Reducing center-attack admission alone cannot fix a frame with no active actor
wrapper work.

The new runs have zero unexpected resets and zero missing cues across40
formation releases, including asteroid/beam overlap. Native death/READY
cleanup shows no stale added shots or movers. The real-frame warning trigger
audit retains some delayed publications (up to73 video frames after final
activation) under the failing timing workload; do not claim exact60-frame
wall-clock publication from a60-NMI counter. Normal and recolored warning
death fixtures clear on the first NMI and resume normally, but both retain
an unchanged17.204ms timing failure. Functional passes do not lift the existing
deployment/physical-hardware release block.

## Reproduction and evidence

```powershell
.\build.ps1 -SkipDeployment -SkipPackageChecks
python tools/benchmark_native_speed.py --before build/native-speed-before/f5d38c744770
python tools/test_motion_clock.py
python tools/test_capacity.py
python tools/test_collision_motion.py
python tools/test_hazard_warning_fire.py
python tools/test_random_formations.py --spacing-only
python tools/profile_motion_budget.py --stage 17
python tools/profile_motion_budget.py --stage 73
```

Routine package smoke is skipped at the user's request. Assembly, native
integrity, layout and complete-archive checks pass. Test bindings and retained
timing failures are in
[NATIVE_SPEED_FAST_PATH_RESULTS.json](NATIVE_SPEED_FAST_PATH_RESULTS.json).
The installed MAME archive is unchanged; use `tools/Start-Mame.ps1` for the
current local test package. Interactive and physical-board testing remain
separate from these automated checks.

The final movement suite passes513 paths,70,463 state samples and2,181,218
checks. It covers all48 full routes, accelerated and pending launches, both
chance art modes, FE orb startup/orbit and twelve ordinary slots. Additional
checks pass:144,844 pool/ownership checks with4,466 renderer cases;342 collision
cases/498 checks;5,508 warning/hazard/fire assertions (including all four Fire
presets through native actor dispatch);208 spacing/geometry cases; and16
configuration/guard unit tests. The FE-only startup suite passes9 paths and
50,769 checks. An invalid synthetic orb shape was corrected after reproducing
its failure on both packages; it was not treated as a passing test.
