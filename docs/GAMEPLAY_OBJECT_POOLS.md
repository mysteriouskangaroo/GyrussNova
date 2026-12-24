# Gameplay objects and shared limits

The current undeployed build reserves `9E20` / `9E90` for the independent
asteroid, leaving ten native + two private ordinary movement records. Center
max13 is a legacy accepted value with an effective ceiling of12. Bullets stay
at10. Copy/render and death-wait paths still include all three private views.
The installed/native inventory below is historical and uses `90A0` for the
asteroid. See [the current scheduler and ownership map](FORMATION_WARNING_SCHEDULE.md).

Inventory, 2026-12-16. This categorizes the installed/native design.
**Ten is the main routed-enemy pool, not the limit for everything moving on
screen.** The current source contains an undeployed13-mover/10-bullet
experiment with adaptive stars. Its actual processing loops and output copies
are shortened; it differs from the older13-admission/full15-scan test.
See [current13/10 results](THIRTEEN_TEN_TRIAL.md). The earlier15/12 allocations
and admission-only trials remain in [Capacity trial](CAPACITY_TRIAL.md).
Neither storage nor a fixture pass establishes safe concurrent capacity.

Use this document when planning density changes. A logical record holds game
state; an output shadow describes its graphics; a hardware sprite is one 8x16
graphics piece. Those three counts are different.

## Categories and ceilings

The ceilings below describe storage and ownership, not a tested combination
that can all be displayed together at full capacity.

| Visible object or behavior | Logical capacity | Which resource it uses | Interaction with other categories |
| --- | --- | --- | --- |
| Ordinary enemies entering along a formation path | Part of **10 routed actors** | Main moving pool | Share slots with center attackers, orbs, and the asteroid. Original regular batches use 8, 9, or 10; survival entry batches use 6. |
| Ordinary enemies attacking out of the center | Same **10 routed actors** | Main moving pool | Transferred out of parked state; not a second ten-slot pool. Current survival scheduling permits one ordinary center attacker alongside a six-enemy entry batch. |
| Enemies waiting in center rings | **36 parked records**, arranged as three bands of 12 | Parked/background pool | Share ordinary enemy identities with the routed pool. An enemy transfers between representations; 36 + 10 does not mean 46 ordinary targets. |
| Chance-stage enemies, including differently colored/artworked enemies | Same **10 routed actors** | Main moving pool | Four sequential ten-target batches, not 40 simultaneous routed actors. Current chance stages do not fire enemy bullets. |
| Spinning orbs, including the power-up-carrying member | **3 or 4 in the current group**, inside the ten routed slots | Three use `9070..9090`; four use `9060..9090` | No separate orb pool. Pending orb allocation reserves space; it does not add capacity. The first respawn on a wave gets a new three-orb group. A second loss delays the next group until the next regular wave. |
| Asteroid / radial obstacle | **1 at a time**, inside the ten routed slots | Tenth actor `90A0`, output `9858`, owner flag `915E` | Leaves at most nine other routed slots while active. Its special controller owns movement and collision. This is not an enemy bullet. |
| Two endpoints with a sweeping wave between them | **1 assembly: 2 endpoints + 1 sweeping element** | Three saved logical/output pointer pairs; normally recycled dead parked-enemy records | Separate controller, not three more routed slots and not three enemy shots. Pointer acquisition has aliases requiring care; see below. |
| Enemy bullets | **8 logical shots** | Separate enemy projectile pool | Fewer may be permitted by stage, population, cooldown, aiming, and firing-window gates. All enemies use the same pool; no per-enemy allowance of eight. |
| Player single fire | **3 volleys / 3 projectile images** | Three player-shot records | Independent of the eight enemy-shot slots, but shares graphics storage with the pickup in single-fire mode. |
| Player powered double fire | **3 volleys / 6 projectile images** | The same three player-shot records, two output pieces each | Six independently allocated shot records do not exist. Each pair moves and retires together; a hit clears both pieces of that volley. |
| Power-up pickup released by the special orb | **1 active pickup**, drawn in two pieces | Separate pickup state, borrowed player-shot output halves | Its two display records overlap the second pieces of powered volleys 1 and 2. Not two additional shots or enemies. |
| Enemy explosions and floating point awards | Reuse the affected enemy record | Moving or parked record and its output | A killed enemy can still occupy a slot until its effect/award expires. Do not count every nonzero activity byte as a living target. |
| Player ship | **1 currently active ship** | Its own state at `9000`, output starting `9800` | Does not consume one of the ten enemy records. Two-player play alternates; it does not add a second active ship pool. |
| Ship-death particles | **14 temporary pieces** | Reuse projectile output positions `9900..9934` | Death effect, not fourteen additional shots or hostile objects. |
| Formation warnings, READY, scores, captions | Tile video memory | Character/color RAM | No routed-enemy or hardware-sprite allocation, but drawing/erasing still costs CPU time. |
| Native starfield and travel stars | Software decorative sprites plus temporary reused outputs | Main-Z80 star updates and Konami sprite conversion/queues | Eight dedicated positions are drawn twice; idle outputs provide additional stars. They consume CPU/rendering capacity, not enemy identities. See [Star budget](STAR_BUDGET.md). |

Different ordinary enemy colors, artwork, routes, rotation directions and
entrance types select behavior/data inside these pools. They do not establish
another independent allocation pool. The inventory covers the normal active
gameplay update and the known death/travel reuse; it is not a complete catalog
of attract-mode decorative graphics or a species-name taxonomy.

## Address map

Addresses are main-Z80 hexadecimal. Ranges in the record column give **record
starts**; the shadow column gives the complete occupied output range.

| Owner | Logical record starts / stride | Output shadow range | Main evidence |
| --- | --- | --- | --- |
| Routed enemies | `9010..90A0`, 16 bytes, 10 records | `9810..985F`, 8 bytes each | Explicit dispatcher `2339..23AD` through `2518` |
| Parked ordinary enemies | `90B0..92E0`, 16 bytes, 36 records | `9860..98EF`, 4 bytes each | `23B0..241A`; current optimized parked update preserves all 36 |
| Player volleys | `9300`, `9310`, `9320`, 16-byte spacing | `9900..9917`, 8 bytes per volley | `1F5C`, powered initializer `2008`, updater `204A` |
| Enemy bullets | `9330..93A0`, 16-byte spacing, 8 records | `9918..9937`, 4 bytes each | `2190`, allocator `2BB3..2D19`, collision `5921` |
| Pickup | State `92F0`, supporting fields `92F1..92F6` | `9904..9907` and `990C..990F` | Orb death `2B69`; pickup controller `2203` |
| Asteroid | `90A0`, ownership `915E` | `9858..985F` | Controller `4516..4609`; generic dispatcher skips it while owned |
| Endpoint/wave assembly | Pairs `9611/9613`, `9615/9617`, `9619/961B`; owner `92BE` | Indirect, one 4-byte view per pair | Pointer capture `24A2` / `24FC`; controller `4816..4AB2` |

The 16-byte spacing does **not** mean every byte is private object state.
Several tails are global variables: `90BE` is enemy-fire cooldown, `90CE` is
player fire-edge history, `930E` is the weapon power flag, and `932E` is the
wave hazard's angular center. Expanding a record or treating its unused-looking
tail as free RAM can corrupt another subsystem.

## How ordinary enemies share the pools

An arriving routed enemy parks through `27AD..2809`: its identity selects a
background record, the position is copied, and the moving record is cleared.
An attack release through `32EE..332D` performs the reverse transfer.
There are 36 ordinary identities in a regular wave; orbs and hazards have
separate special behavior, even when they borrow these records.

The parked pool supports shared ring motion and specialized work. It is not
another 36 instances of the general route interpreter. Survival starts twelve
ordinary enemies in the native inner ring, sends the remaining 24 in four
six-enemy batches, and reuses the existing attack machinery. No fifteen-actor
upgrade was needed or delivered for that survival implementation.

The ordinary allocator also searches fewer moving slots at high population.
The detailed native population table is in
[Enemy capacity assessment](ENEMY_CAPACITY_ASSESSMENT.md). Pending orbs reserve
`9060..9090`; their actual spawn checks the required slots are free. Slots
occupied by explosions or score popups are not available for a new actor yet.

## The two-endpoint wave hazard

This is the lethal object described as a wave between two endpoints. The
controller initializes two endpoints around an angular center, then moves a
third element across the interval. The sweeping position is calculated from
the low three frame-counter bits at `4900..4914`. Both endpoints have ship
collision checks; the middle element has its own lethal check at
`4917..492F`. Endpoint/player-shot collision is separate at `49C2..4A35`.
Destroying an endpoint clears the sweeping output. The middle element is not
an independently allocated, shootable third enemy.

One global active flag `92BE` and three saved pointer pairs allow one assembly,
not one per ordinary enemy. Launch requires three saved records (`9610 >= 3`),
the `92DE` enable, an expired `92CE` cooldown and remaining enemy population.
The saved records are normally dead ordinary identities protected from native
reinforcement reuse at `3689..36AE`. They are not free records that can
simultaneously hold ordinary parked enemies. Its controller uses record `+01`
as state, so a counter that only checks ordinary activity at `+00` misses it.

There is an important **identity-to-address alias** to keep in the inventory.
For a moving-enemy death, `2B51 -> 24FC` calculates the saved pair as:

```text
logical = 90B0h + 16 * identity
output  = 9860h +  4 * identity
```

That helper does not bound the identity to `0..35`. Departed special orbs use
identity `28h` or `2Ch` (`474F..4779`), which would produce these pairs if
captured before the three-entry table fills:

| Identity | Calculated logical record | Calculated output | Existing owner |
| --- | --- | --- | --- |
| `28h` | `9330` | `9900` | Enemy bullet 1 state; player volley 1 output |
| `2Ch` | `9370` | `9910` | Enemy bullet 5 state; player volley 3 output |

This address arithmetic is established from source; that unusual live kill
order has **not** been validated here. The observed wave-hazard capture used
ordinary background records `9100/9170/91C0` and outputs `9874/9890/98A4`.
Do not generalize that observation into a guarantee that every saved pointer
always belongs to the background pool, or change orb/bullet allocation without
testing the special-kill-first case and duplicate saved pointers.

## Enemy shots and player shots

Enemy bullet storage has a hard existing ceiling of eight. The allocator scans
only the first allowed number of records. In addition to the stage allowance
at `908E`, high ordinary population lowers that search limit:

| Counted population `9605` | Maximum records searched, also capped by stage allowance |
| --- | --- |
| 36 | 2 |
| 35 | 4 |
| 34 | 6 |
| 33 or fewer | Up to 8 |

This describes the native ordinary `0..36` population range. Orbs also affect
the population counter; it is not a general formula for an enlarged population.
Allocation limits are not an immediate cull of bullets already in flight.
Cooldowns, firing windows, aim/radius tests and free slots can reduce actual
launches further. Nova's fire-opportunity, spread and velocity changes retain
this eight-record pool. A faster shot normally occupies its record for less
time, so increasing speed can change turnover without adding slots.

The player allocator examines three records (including its borrowed native
count at `3504=03`). Single fire sets state `FF`; double fire sets `FE` and
creates two graphics pieces around the ship's firing angle. `2119..214A`
updates the pair together. The paired collision paths `5A77..5AE5` clear both
output halves when a volley hits. Thus “six player shots” means three paired
volleys, not six shots with independent trajectories and lifetimes.

The pickup controller borrows the second output halves of player volleys 1
and 2 while the weapon is in single-fire mode. Collection enables paired fire
through `930E`. Increasing player-shot count needs more than changing the
allocator count: initialization, update, collision scans, pickup ownership,
output conversion, copy coverage and death cleanup all assume this layout.
The endpoint hazard explicitly checks the three player volley records too.

Ordinary enemies and departed orbs use the normal shot-hit/explosion path.
The asteroid instead reasserts its live state in its dedicated controller;
it does not follow the ordinary destruction path. Enemy bullets are tested
against the ship; the normal collision scans do not implement player-shot
versus enemy-shot cancellation. The endpoints explicitly test player volleys,
whereas the sweeping middle element tests the ship. These distinctions must
survive any common collision-code refactor.

## Graphics and timing are shared by every category

All these sprite-based categories compete for the same Konami rendering work.
The hardware window has 48 resident 8x16 pieces, reused during the raster.
One enemy may need two pieces; one powered volley uses two; larger effects
also consume output. Therefore 48 pieces does not mean 48 enemies or a fixed
48-object whole-screen ceiling.

The four native regional queues have post-append count clamps of
23/41/41/23 pieces. These are not independent guaranteed budgets. Concentrated
objects can overflow or clip while a similarly populated distributed scene
works. Tile warnings avoid sprite allocation but still add CPU work.
See [the renderer trace](ENEMY_CAPACITY_ASSESSMENT.md#what-the-sprite-limit-actually-means).

Increasing anything requires checking logical ownership, collision coverage,
output/copy ownership, regional queue appends/emission and both CPU deadlines
together. A free logical slot does not establish spare processing or raster
capacity. The existing main-frame deadline is **16.5000165 ms**.

The earlier [fifteen-actor proposal](FIFTEEN_ACTOR_FEASIBILITY.md) is historical:
its suggested `9B30..9B7F` allocation now overlaps score RAM (`9B30..39` and
`9B40..67`). It cannot be used as a current free-RAM plan.

## Observation evidence and limits

Source anchors come from source-built canonical disassembly and the named
variation source. No supplied original CPU ROM was read. The new observer is
read-only; optional board selection uses the existing developer stage control.
No gameplay, assembly, archive or deployed ROM was changed for this inventory.

```powershell
python tools/profile_object_pools.py
# Inspect later hazards with the existing developer stage selector:
python tools/profile_object_pools.py --stage 17
# Explicitly inspect the last verified package when checkout fingerprints differ:
python tools/profile_object_pools.py --stage 17 --recorded-package
```

The recorded-package run observed 15,000 frames, starting with a developer
jump to board 17. It captured 64 asteroid launches and 18 endpoint/wave
launches. Peaks were ten occupied moving records, 25 occupied parked records,
eight live enemy bullets and three player volleys. Powered fire and a released
pickup were not observed in this run; their capacities above are source-traced,
not claimed as observations. Maxima occurred on different frames.

The run also reproduced **one NMI overrun: 17.224935 ms on board 18, frame
8720, active state 7, live ship, no pending formation, asteroid or wave hazard**.
The gameplay harness consequently reports `passed: false`; there were no
unexpected resets or nested NMI entries. This is an unresolved existing timing
finding, not a successful density regression or evidence that extra objects fit.
It needs diagnosis before any density increase is called validated.

The checkout's source/tool fingerprints differed from the stored verification
report. The explicit recorded-package option verified and observed the exact
last verified archive, rather than claiming a fresh build of this checkout.
The evidence records both identities. Full logs and two hazard snapshots are
under `src/gyruss-nova/build/object-pools-stage-17/`; the portable report is
[Object-pool observations](OBJECT_POOL_OBSERVATIONS.json). These measurements
do not establish an exhaustive concurrency maximum or physical-board safety.
