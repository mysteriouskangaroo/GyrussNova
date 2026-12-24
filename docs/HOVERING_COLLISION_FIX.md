# Hovering center enemies and player shots

## Single shots at the center

Near the center, the projection tables can map several bearings to the
same screen pixel. A single shot used to require a difference of at most
three angle steps, even when the projected centers coincided. The selector
at 5AE6 now uses these symmetric limits for single shots at parked ships.

| Ring | Native radius byte | Angle steps either side |
| --- | ---: | ---: |
| Inner | 240 | 8 |
| Middle | 216 | 6 |
| Outer | 192 | 4 |

The limits cover coincident bearings at the native radii. They stay below
half the minimum separation of 21 steps within a ring. This is a bounded
angular test. It can also count close shots whose centers project to
neighboring pixels. The existing moving radial band, paired shots, asteroid
interception, routed targets, scoring and enemy fire retain their rules.
There is no extra scan or persistent state.

`python tools/test_hovering_collision.py` derives 18 same-pixel cases from
the source-built projection tables. The previous package missed all 18.
The suite also exercises 64 firing phases starting at radius 45, the first
position after launch at 40 and one five-unit step, alongside the earlier
radius-28 cases. `python tools/test_collision_motion.py` tests both sides
of each boundary and one step beyond, in all three slots and both phases.

## Earlier radial correction

The parked-enemy collision selector used fixed ring radii, while the actual
enemy views move radially with the native oscillator at9476. For example, an
inner-ring enemy whose native radius is240 can be displayed at217. The old
selector searches the middle identity pool at that radius, so a shot through
the visible inner-ring enemy cannot hit it. Static-position collision fixtures
and the actor-only optimization benchmark did not cover that mismatch.

The defect reproduces both in the last optimized source-built archive and in
the archive preceding native-speed dispatch. That comparison does not identify
the latest dispatch optimization as its cause. The preserved original test
found293 missed aligned hits out of672; the complete before/fixed regression
and exact package bindings are recorded in
[HOVERING_COLLISION_RESULTS.json](HOVERING_COLLISION_RESULTS.json).

The shared5AE6 selector now subtracts the displayed9476 displacement before
choosing a ring. It keeps the same twelve identities per ring and the same
single/paired angular tolerances. A13-unit radial band covers the12-unit
relative movement possible between collision checks: shots move5 each frame,
and rings can move1 in the opposite direction. The first correction retained
the old11-unit band and still missed two travelling-shot cases; that rejected
source-built candidate is preserved under
`src/gyruss-nova/build/collision-hover-before/6ae351e3d46b/`.

H remains the shot bearing, L remains the raw shot radius, and DE retains the
angular bounds. This matters when a parked miss continues to routed enemies.
The code reuses the retired single-shot selector at5B00 and adds no new pool
scan, actor, RAM allocation or CPU clock change. Enemy-projectile/ship
collision remains unchanged.

Run `python tools/test_hovering_collision.py` for actual full enemy updates,
all36 parked identities,64 firing phases, fixed-ray shot travel, nearby radial
and angular misses, projectile consumption and actual50-point score commits.
Run `python tools/test_collision_motion.py` for formation/private mover hits
and misses, including nonzero ring offsets on the routed fallback.

The rebuilt image passes2,016 hovering cases:960 intended hits,1,056 misses
and960 score commits. The same test reproduces303 missed aligned hits in the
faulty archive. All414 formation/private collision cases and144,844 capacity
checks also pass. Only5AE6..5B19 and the native5FB0 integrity compensation
change in the main CPU image; the Konami CPU image is unchanged.

The15,000-frame loop4 run has no resets or nested interrupts and clean death
cleanup, but23 regular returns still exceed16.500ms, peaking17.811ms. Different
natural play prevents attributing a timing improvement to this correction.

The local source-built archive is rebuilt with
`./build.ps1 -SkipDeployment -SkipPackageChecks`. Routine package smoke stays
skipped as requested. Targeted emulator fixtures establish those scenarios,
not physical-board safety. The existing hardware timing/deployment block stays
in force; the installed MAME archive is not replaced.
