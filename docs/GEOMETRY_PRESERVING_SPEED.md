# Speed without larger formations

[Combined straight entry steps](ENTRY_STEPS.md) preserve the logical clock
below and avoid repeating the complete actor update on eligible segments.

Entry% and Enemy% now change how quickly native movement steps are executed.
They do not increase step length. A150% formation follows the same route and
turns at the same places, completing its movement in about two thirds of the
time. Bonus% multiplies Entry% on chance stages. Tuning values in the workbook
were preserved; only their descriptions and implementation changed.

The previous code multiplied each displacement while leaving route-segment
timers and entry delays unchanged. A150% actor therefore moved farther before
its next turn. This caused the enlarged formations reported in loops3 and4.

## Implementation

- All eight vector tables at9C00..9DFF are expanded once at boot, at native
  magnitudes. Native960A/44A2 still selects autonomous difficulty vectors.
- A fractional clock schedules complete native actor updates. Route timers,
  turns, movement and pending launch waits advance together. Regular entry
  states0/1/4/6 use Entry%; other independent states use Enemy%. Chance uses
  Entry times Bonus. Fractional rates are expressed in sixteenths; the
  supported combinations need at most three updates per real frame.
- Retired actor bytes9E40..9E4B hold clock state. They are never routed slots.
  The shared A600 page holds the clock/dispatch helpers without larger chips,
  new RAM or altered CPU clocks. The thirteen routed slots are counted once
  per real frame, including actors receiving multiple native updates.
- Enemy fire is evaluated only on the last update, using the real frame.
  Fire% and shot speed stay independent from movement speed. Native9400 is
  restored after every actor; chance-stage firing remains forbidden.
- Warning prediction traces native geometric steps and uses native arrow
  bearings. Its path does not grow at faster speeds. The sixteen random bins,
  sprite-overlap requirements and30-degree arrow bound are retained.

Independent homing enemies still react to the player's position when their
native AI updates. A player moving differently over real time can therefore
change their pursuit path; speed does not scale their displacement vectors.
Separately configured launch spacing may intentionally change group spacing.

Native integrity dependencies also remain active. In particular,1581 derives
coin/start state from sum24C1..25C0=E6. The build generates the dead `LD B,n`
immediate25B0 to retain that sum after the dispatch change. No integrity
algorithm, failure branch or CPU clock was bypassed.

## Regression requirements

`tools/test_motion_clock.py` runs the packaged Z80 code against the packaged
native state dispatcher at matching logical times. It covers all48 complete
formation routes at three speed combinations, delayed and active starts,
both chance art modes, all six exit renderers, eight attacker/return states
and all13 moving slots. Every actor/view byte
must match. It also checks all256 native vector words,72 clock combinations
over64 phases and one real-frame firing opportunity per actor frame.

Run progression, physical warning-origin and exhaustive bin tests alongside
this test. Inspect actual upper-loop play and record original-clock NMI and
renderer audits before any deployment. Keep the native route, turn and
launch-wait comparisons when adding supported percentages; a displacement
or screenshot-only test cannot establish this property.

Current results and exact package bindings are in
[MOTION_CLOCK_RESULTS.json](MOTION_CLOCK_RESULTS.json). Geometry/functional
passes are separate from timing. The current13-mover/10-bullet experiment
still exceeds the original16.5000165ms NMI deadline in upper loops, so it
remains blocked from deployment and hardware export. Package checks were
skipped as requested. The installed MAME archive was not overwritten.

## Budget investigation

Original-clock diagnostic trials each ran15000 frames, reached regular and
chance gameplay, and retained collision work. Caps below refer to admission,
not a reduced compiled record pool. The workbook was left unchanged.

| Trial | Center cap | Bullet cap | Entry / Enemy / Bonus | Peak regular NMI, no nested entry | Peak chance NMI, no nested entry |
| --- | ---: | ---: | --- | ---: | ---: |
| Loop3 settings, lower caps | 8 | 6 | 150 / 125 / 175 | 22.400 ms | 25.580 ms |
| Reduced movement trial | 8 | 6 | 125 / 125 / 100 | 22.292 ms | 19.665 ms |
| Native movement trial, loop4 | 8 | 6 | 100 / 100 / 100 | 18.222 ms | 17.027 ms |

None meets the16.5000165ms deadline throughout its run. Nested-entry latency
is also recorded separately, rather than hidden behind the single-entry peaks.
These are different live scenarios, not identical workload benchmarks.

In the lower-cap chance peak, routed-actor work takes14.799ms, within which
entry-route work takes10.755ms. Enemy bullet work takes zero. Native stars
take2.701ms and collisions2.242ms. The inclusive routine timings overlap;
do not add route, actor and whole-enemy timings together. Lowering bullets
alone cannot repair that scene, nor does Center max reduce incoming groups.
The100% regular peak has little actor work, so movement optimization alone
also cannot repair every transition spike. Further engine work must include
warning/transition costs and complete original-clock lifecycle measurements.

Detailed bindings, effective cap samples, function timings and rejected
diagnostic limitations are in [MOTION_BUDGET_RESULTS.json](MOTION_BUDGET_RESULTS.json).
The profiler snapshots its Lua observer for each run. Optional profile trials
substitute mutable cached DATA after boot; they never alter instructions,
clocks, collision state or the native integrity checks. A chosen permanent
configuration still requires assembly and tests of its actual archive.

## Redundant paint optimization

The later [rendering optimization](MOTION_RENDER_OPTIMIZATION.md) preserves
complete native actor updates while deferring superseded special chance-art
paints within a real frame. Normal phase-based art and transitions still paint.
Its updated505-path comparison covers both art modes and every planet exit.
See that report for the newer package and original-clock measurements; older
motion/budget reports above remain historical evidence for their own builds.
