# Wide spread and incoming-shot speed

The current variation aims at the player's current angle and points about
30 degrees to either side. The side offsets are21 of256 angular units,
or29.53125 degrees. Actor-phase lanes remain left/centre/right/centre.
Targets are sampled at launch, with no movement lead or later homing.

Each incoming bullet travels between100% and133% of its native stage speed.
This changes the signed radial velocity consumed by the actual movement
routine, so faster bullets reach the ship's orbit sooner. Angular stepping
and the existing firing schedule retain their earlier rules. The25% increase
in eligible firing opportunities and the eight native bullet slots remain.

## Movement evidence and sampler

Canonical `2190` iterates the eight incoming-shot records. At `21BB`, it reads
velocity from record `+07/+08`, adds it to the radial-position/fraction pair,
and stores the resulting position. Negative velocity decreases the radial
coordinate. Collision entry `5921` loads the player's angle and radius `28`;
`5B79` compares incoming bullets with that orbit. These are actual travel-speed
fields, separate from the window/cooldown state that schedules launches.

All18 native stage velocities remain `FE00..FE67`, with magnitudes409..512
in fixed-point units. Let `e` be the native velocity's low byte. The sampler
computes threshold `169-floor(e/3)`. It mixes the Z80 refresh register with
the enemy angle, doubles the byte, and accepts it only below that threshold.
The accepted even delta is subtracted from the signed native velocity, making
its inward magnitude larger. The resulting maxima for the five native speeds
range from132.61% to132.93%; integer precision keeps every shot within133%.

Mixing the enemy angle reduces refresh-only correlations that can produce
repeated similar speeds. This is deterministic variation from instruction
history and position, not independent uniform randomness. It consumes neither
new RAM nor the enemy-route random state. The guarded byte domain bounds the
threshold loop at35 iterations and rejection sampling at12 attempts. Unit
tests exhaust the refresh phases and enemy-angle domain for that retry bound.

The routine still fits `2BB3..2D19` with the fixed data records at `2C37/2C46`.
There is no extra ROM, RAM or object allocation. The discarded load at `5FAF`
now reads immutable ROM `00C3` to balance the unchanged full-program checksum.
All native integrity algorithms and failure branches remain enabled.

## Reproduce validation

```powershell
./src/originals/asm/build.ps1
./src/gyruss-nova/asm/build.ps1 -SkipDeployment
python -m unittest discover -s tests -p 'test_*.py' -v
python tools/test_enemy_fire.py
python tools/test_bullet_travel.py
python tools/test_firepower_gameplay.py --jobs 3
python tools/test_live_bullet_speed.py
```

The launch fixtures test all eight difficulty phase schedules, widened aim
lanes, angle wraparound, movement states, speed bounds and native slot/cooldown
limits. They execute source-built code and observe the actual trajectory
target at `2CB5`. There are9,011 canonical and9,251 variation cases.

The new travel test launches576 bullets per tree across all18 stages and
varying angles. It calls the native `2190` updater, measures displacement over
ten updates and observes the exact update on which the bullet reaches the
ship's `28` orbit. Each result must agree with its launch velocity and stay
within the requested range. Some samples must actually exceed130% speed and
arrive sooner than native. Fixtures and a call stub occupy mapped RAM in the
test process only; no ROM bytes are modified.

Real-input gameplay scenarios check difficulties1,5,8, all three live aim
lanes, deaths/respawns, challenge transitions, at least four wave clears,
delayed checksum returns, no unexpected reset, pool limits and observed NMI
timing. They also record gameplay-only and dense-scene interrupt maxima.
The bounded stationary segment exercises death through normal input controls.

These tests do not establish exhaustive hardware timing, collision geometry
or physical-board suitability. Interactive play and board timing review remain
required. Scoring, sound, graphics and player shooting are unchanged.

## Recorded results

[Validation record](WIDE_SPREAD_VALIDATION.json):25 source-only tests, both
launch-fixture suites,576 actual-travel cases per tree, all six real-input
gameplay scenarios and the exact installed-archive smoke test pass.

The travel fixtures measure100–132.92% of native inward travel speed.565 of576
variation samples arrive at the ship's orbit sooner, and91 exceed130% speed.
Canonical samples all measure100%.

A read-only observer layered over the same difficulty5 gameplay scenario
confirms variation during play, rather than just in isolated fixtures:

| Travel speed relative to native | Observed shots |
| --- | ---: |
| 100% to below110% | 54 |
| 110% to below120% | 46 |
| 120% to below130% | 44 |
| 130% to133% | 43 |

The187 live shots range from100% to132.76%. These counts describe one scripted
run, not a fixed distribution. The observer remains captured through the
frame callback so Lua garbage collection cannot silently remove its tap.

Each variation run clears five waves, observes challenge/death/respawn paths
and four native round-check returns, with no unexpected reset or invalid aim,
speed or pool count. Gameplay NMI maxima are15.554/15.659/15.106ms at
difficulties1/5/8; dense-scene maxima are14.029/13.969/14.440ms. The all-mode
maximum is16.002ms against a nominal16.5ms frame period. These are scenario
measurements, not exhaustive timing bounds.

The deployed archive's member paths and bytes match the retained tested
candidate. The exact installed archive also passes loaded-chip/startup/input
checks, and the original pre-build backup remains recoverable.
