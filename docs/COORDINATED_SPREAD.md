# Coordinated enemy spread

This records the earlier moderate spread. The current
[wide spread and incoming speed](WIDE_SPREAD_SPEED.md) update uses about30
degrees either side and100–133% travel speeds. The v2 results below remain
historical evidence for the earlier build.

The requested moderate spread targets the player's current angular position
and points about 15 degrees to either side on the ship's circular orbit.
The native angle has 256 units per turn; eleven units is 15.46875 degrees.

Enemies divide their aim among left, centre, right and centre lanes, selected
by the low two bits of their native actor phase. Thus half of actor phases
aim directly at the ship and a quarter aim to each side. Each launch samples
the current ship angle once; the same selected angle controls firing
eligibility and trajectory setup. Moving shots do not use the original
quarter-turn movement lead, and bullets do not home after launch.

This gives successive enemy shots shared target lanes around the ship.
Launch timing, global cooldowns and the eight native bullet slots still apply;
it does not require simultaneous extra bullets from each enemy or new memory.
Which lanes appear in a particular volley depends on active enemies and
available slots. Native angular stepping, speed variation and player movement
mean these nominal aim points are not guarantees of exact impact positions.

The previous 25% opportunity increase, widened eligibility cone and 100–125%
radial speed range remain. Scoring, sound, graphics, player shooting and enemy
routes remain unchanged by this update.

## Source and hardware constraints

The change stays inside `2BB3..2D19` of the variation's second main-Z80 chip.
The stage parameter records at `2C37/2C46`, all other firing code after `2C55`,
the native eight-slot updater and physical chip capacities remain intact.
There is no new RAM, ROM region, per-shot state or graphics allocation.

The longer target calculation fits by removing the old movement-lead selector
and compacting the existing population cap. For populations0..32,
`74-2*population >= 10`, so taking its minimum with the existing slot parameter
`N <= 8` has the original result. For all other populations, the arithmetic is
the same as before. Build validation checks all19 parameter-pointer rows for
`N <= 8`, in addition to the physical updater's eight-slot limit.

The target is cached in C, then AF-prime after allocation, exactly as in v1.
E is scratch during offset multiplication and is overwritten by the original
distance/pool setup. B and D retain their cone-width values. The offset
arithmetic wraps across255/0 correctly. The body after `2C55` remains unchanged.

The third main-Z80 chip changes only the low operand of the discarded load at
`5FAF`, now reading immutable ROM `00F3` before `LD A,5A`. This balances the
unchanged native full-program checksum. All additive/XOR checks, delayed
round-end checks and conditional failure paths remain enabled. The Konami-1,
graphics, PROMs and sound images are unchanged.

## Validation

```powershell
./src/originals/asm/build.ps1
./src/gyruss-nova/asm/build.ps1 -SkipDeployment
python -m unittest discover -s tests -p 'test_*.py' -v
python tools/test_enemy_fire.py
python tools/test_firepower_gameplay.py --jobs 3
```

Focused MAME fixtures execute actual source-built code. They observe A at
`2CB5`, where the cached target enters trajectory setup. They verify centre
and both side lanes, angular wraparound at0/255, movement-state changes,
angular-turn direction, retained opportunity counts, cone boundaries, speed
bounds, cooldown exceptions, empty/full pools and population caps. The variant
has9,219 cases, including240 spread cases:60 left,120 centre,60 right.
The unchanged canonical program has8,979 cases.

The real-input scenarios separately observe live targets and require all
three lanes to occur, with no other offset. They retain the four-clear,
challenge, player-death, delayed-integrity-return, no-reset, pool and observed
NMI deadline assertions at difficulties 1, 5 and 8. No RAM/ROM injection is used in
those gameplay scenarios. Parallel scenarios have separate ROM inputs and
runtime configuration directories; they do not interact.
A bounded stationary-input segment waits for a real player death before
resuming rotation/fire, so the easiest setting also exercises respawn. It
changes only controls, never RAM or ROM. Constant circling can evade all the
current-position shots in the original script at difficulty 1.

These checks do not prove exact interception geometry, exhaustive worst-case
timing or physical-board suitability. Interactive play and board timing review
remain required. The original eight slots can still constrain visible density.

## Recorded result

[Validation record](ENEMY_SPREAD_VALIDATION.json): all24 source-only tests,
8,979 canonical fixture cases and9,219 spread fixture cases pass. The six
real-input scenarios pass at difficulties1,5,8, including real deaths/respawns,
challenge transitions, at least four clears and three delayed checksum returns.
No unexpected reset, invalid speed, invalid target or pool overflow occurs.

Live spread shots use left/centre/right targets as follows:

| Difficulty | Left | Centre | Right |
| --- | ---: | ---: | ---: |
| 1 | 14 | 49 | 20 |
| 5 | 26 | 94 | 43 |
| 8 | 34 | 132 | 40 |

These are scenario counts, not a fixed probability or rate comparison.
The maximum observed NMI service time remains16.002ms against the nominal
16.5ms frame period. This is measured scenario evidence, not an exhaustive
timing proof. The final deployed archive has identical member contents to
the retained tested candidate and passes exact installed-archive smoke checks.
