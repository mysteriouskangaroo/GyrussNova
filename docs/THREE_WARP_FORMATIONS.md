# Three warps and reflected planet formations

Every planet starts with three regular combat waves, including the first
Neptune visit. The sequence is:

| Wave | Warp caption | Entry formation |
| --- | --- | --- |
| 1 | 3 warps | Original first-wave order and path |
| 2 | 2 warps | Wave1 reflected left-to-right |
| 3 | 1 warp | Wave1 reflected top-to-bottom |
| Chance | Planet approach | Existing four bonus groups |

The current [random entrance feature](RANDOM_FORMATION_ENTRANCES.md) applies
one shared rotation/reversal after this base selection, on regular and chance
batches. The normal/X/Y sequence remains the reusable underlying formation
transform; absolute entrance positions now vary and get matching warnings.

The screen directions above use the user's flip convention. Wave3 is an
independent reflection of wave1; the two reflections are not combined.
Each planet keeps its own original first-wave formation, and the sequence
repeats in later loops. Native actor counts, scoring values, initial launch
waits, firing rules and physical chip limits remain. Bonus enemies still
never shoot; planet travel and immediate/static bonus results remain.

## Stage and route trace

Canonical Ghidra/source analysis is recorded in
`src/originals/GAME_RULE_TRACES.md` and reproducible annotations at3530,
3581,38C9,0DF2,4F16 and4F37. The original first game begins at960B0, the
second position of Neptune's three-wave cycle. Native chance selection at
0DF2 uses `(9609+1)&3==3`; variation0DF3 replaces INC A with NOP, selecting
`9609&3==3`. Raw960B now means0/1/2 regular,3 chance in each four-stage set.
Both player templates and native state save/restore remain unchanged.

Adapter4F3F returns `(raw960B-1) mod24` to the eight traced original table/text/
planet readers. Music089A/08AD instead uses raw960B directly; see
[wave music](WAVE_MUSIC.md). Captions therefore begin3/2/1 to Neptune while stage
numbers still begin1. Four-group pointer rows at5152 reuse the original
planet's first-wave records for all three regular waves. Neptune uses the
original opening row0; other planets use3/7/11/15/19. Chance rows2/6/10/14/
18/22 stay byte-for-byte. Entry-vector selection4F16 uses those same base
speeds for regular entry. Secondary9477 and challenge4F11 paths remain.

3581 calls4F48 for initial polar angle and4F65 for route selection. For the
native renderer (Konami1 F273/F2DC, E400/E600 trig, driver ROT90), display X
follows cosine and Y follows sine. Left/right reflection is128-angle;
top/bottom is-angle. Both reverse angular velocity. Toggling routebit7 uses
the existing26EF heading reflection128-heading throughout every segment.
Raw phase3 keeps bonus routes unchanged. Native9407 cocktail rotation is
preserved. Existing fractional phases are retained; no new state is allocated.

The original4F37 duplicated2x vector updater is replaced by two calls to
unchanged4EDB with the table pointer saved between them. This frees48 bytes
for the three adapters without expanding any chip. The diagnostic4EC5 caller
at1249 still enters4F37. Fixture comparisons require identical fixed-point
positions and documented register results for all256 headings across six
vector tables. The route tests cover the native multiple-of8 headings, for
which the vector tables have exact reflection symmetry.

## Capacity, integrity and validation

Only the three existing8KiB main-Z80 chips change. No RAM, actor, projectile,
art, sound chip, larger ROM or emulator dependency is added. 0CB6..0CF6 and
all native integrity/failure paths remain. Changes under34A3..35A2 use the
existing unreachable34FE XOR compensation;5FB0 balances the full-program
sum through its discarded low-ROM read. The37B9 speed table stays unchanged,
preserving its overlapping copyright sum/XOR dependencies.

`tools/test_three_warp_formations.py` executes all24 cycle rows, four batches
and both cocktail orientations; compares624 complete Nova entry traces with
208 canonical traces; checks1536 native2x vector cases. Live observer games
require opening3/2/1 Neptune captions, multiple clears, real death/respawn,
no reset/nested NMI, preserved firing/spread/pools, no-fire bonus stages,
working player kills, immediate awards and the full jingle. Developer-control
reference tests cover all256 selectable boards; chance boards are now4/8/12.

These are source and emulator observations. Interactive gameplay and physical
board timing/chip review remain required before hardware installation.

## Reusable formation interface

Define a formation once, then choose a transform independently. The authoring
helper `tools/formation_model.py` is isolated, deterministic code: it accepts
records and a flip, returns new records, reads no stage/RAM/random state and
can be rerun without starting MAME. It supports all four choices:

| Flip | Screen effect | Native angle | Route high bit |
| --- | --- | --- | --- |
| `none` | Unchanged | angle | Unchanged |
| `x` | Left/right | 128-angle | Toggled |
| `y` | Top/bottom | -angle | Toggled |
| `xy` | Both | angle+128 | Unchanged |

Angles wrap modulo256. Route low7 bits and launch waits are preserved. Both
flips together rotate the path180 degrees, retaining its direction of travel.
New formations can use this same interface if they use the native entry-route
format. Arbitrary later attack AI and ship-targeting are separate consumers;
these entry transforms do not automatically mirror that later behavior.

A formation batch is a JSON list of `[angle, route, launch_wait]` byte triples.
For example, `[[32,3,12],[64,3,12]]` can be passed through:

```powershell
python tools/formation_model.py my-formation.json --flip xy --format asm
```

The helper prints a count-prefixed ASM data block for review. It never edits
ROMs, deploys, reserves space or checks whether a selected route exists. A new
formation still needs native route definitions, source integration in the Nova
variation, physical capacity/integrity review, assembly and gameplay tests.
This keeps reusable authoring separate from hardware allocation.

The shipping ROM currently uses the shared3581 initializer and4F48/4F65
adapters to select normal/X/Y by wave without duplicating formation records.
It does not embed the Python tool or a four-mode selector. A later request for
an XY wave can reuse the authoring transform; wiring a runtime XY selector
would be an explicit assembly change with the same validation requirements.

Run `python -m unittest discover -s tests -p test_formation_model.py` to replay
the independent transform checks. Run `python tools/test_three_warp_formations.py`
to execute the actual source-built Z80 initializers and complete entry paths
for every planet and orientation. These are distinct levels of evidence.
