# Enemy concurrency and sprite capacity

The current [13-mover/10-bullet experiment](THIRTEEN_TEN_TRIAL.md) reduces actual
processing work and retains adaptive stars. It remains undeployed. The earlier
[15/12 experiment](CAPACITY_TRIAL.md) failed original-board timing; its later
renderer/star fixes removed observed clipping. The assessment below describes
the original pools.

For the expanded inventory of every active gameplay category, projectile
ceilings and the endpoint/wave hazard's shared-pointer caveat, see
[Gameplay object pools](GAMEPLAY_OBJECT_POOLS.md). It also records a newer
board-18 timing overrun; the timing figures below remain historical results.

Assessment of the current Gyruss Nova source, 2026-12-15. This is a source
and existing-test assessment; it does not establish a new tested density
limit or change the game. Canonical instruction references below are from
the source-built `src/originals/build/ghidra-main.txt` and
`ghidra-sub.txt`, cross-checked against the variation assembly. No original
CPU ROM input is needed for this assessment.

The follow-up [fifteen-actor investigation](FIFTEEN_ACTOR_FEASIBILITY.md)
adds read-only gameplay profiling, concrete allocation hazards and a proposed
separate-pool architecture. It finds that a simple five-actor extension
cannot be assumed to meet the existing frame deadline.

## Subsequent survival implementation

The survival trial now runs center attacks alongside entries within the
existing pools: one ordinary attacker and six incoming enemies at a time,
with36 ordinary identities total. See [Survival waves](SURVIVAL_WAVES.md).
The original assessment below describes the earlier scheduler and remains
the historical basis for the pool/renderer analysis, not the new rule limits.

## Practical conclusions

| Question | Assessment |
| --- | --- |
| Can center-out enemies coexist with an entering formation? | Yes in principle. They need explicit allocation and scheduling within the existing pools. The present formation initializer can occupy all ten primary slots, so enabling another spawn alongside it would overwrite actors. |
| Is there a fixed whole-screen sprite limit? | There are 48 resident hardware sprite pieces, reused during the raster. They are 8x16 graphics pieces, not 48 enemies. Position, pieces per actor, queue occupancy and processing time determine the usable scene density. |
| How many independently routed enemies fit the existing main pool? | Ten primary actor records, shared by entering formations, ordinary attacks, orbs and a special-object path. This is a pool ceiling, not a guarantee that every combination of ten is safe. |
| Can more than ten enemies be visible and moving? | Yes. There is also a 36-record assembled-formation pool, with shared formation motion and specialized updates. Ten is not a limit on every moving thing on screen. |
| What is the proven maximum before slowdown or missing sprites? | A universal maximum has not been established. Current regression scenes pass, but no exhaustive combined density/raster stress test has measured that boundary. |

## Why concurrent center-out enemies require scheduler work

Main `324B` first checks the player, then pending entry work at `9601`.
While entry work remains, it branches to `3530` rather than servicing the
normal attack/orb allocator. This is a scheduling restriction, not a hardware
rule prohibiting two kinds of motion at once.

`3539/353D` start formation allocation at logical `9010`, output `9810`.
`3563..357C` initialize the batch at strides of 16 logical bytes and eight
output bytes. The current catalog has regular batches of 8, 9 or 10 actors;
every chance-stage batch has 10. `35CA..35DE` waits for all ten primary
activity bytes to clear before releasing the next batch. `902E` is the batch
latch. The variation retains these ownership and completion mechanics.

Consequently, unrelated actors cannot simply be left in the last slots:
the next large batch can overwrite them, and the all-ten-empty barrier can
also wait on them. Both allocation and completion ownership must change.

A reasonable first design would reserve two of the existing ten slots for
center-out attackers, with at most eight formation actors allocated at once.
Ten-enemy batches would need split launches or another explicit scheduling
rule. That is a proposed experiment, not a measured safe configuration.
It would also need compatible warning timing, collision/kill accounting,
stage completion and death cleanup. Preserve score values; account for any
new targets through the native score and population paths.

Reusing members of the existing 36-target wave for these attacks is a more
conservative first step than increasing the total wave population. Expanding
the background records into a second general route interpreter would be a
larger change with a separate CPU and collision budget.

## Logical object pools and existing throttles

| Resource | Established size/use | Evidence |
| --- | --- | --- |
| Primary actors | Ten records `9010..90A0`; eight-byte shadows `9810..9858` | `2339..23AD` explicitly dispatch each pair through `2518`. The tenth normal dispatch is skipped while `915E` is set. |
| Assembled-formation actors | 36 records `90B0..92E0`; four-byte shadows `9860..98EC` | `23B0..241A` scans the count borrowed from source-built byte `09E7=24h`. `36E9..375B` also walks 36 records. |
| Ordinary enemy bullets | Eight logical records `9330..93A0` | Existing updater `2190` and `docs/ENEMY_FIREPOWER.md`. Difficulty and cooldown rules may allow fewer. |
| Player shots | Three logical records `9300/9310/9320` | `1F5C` allocation; paired fire uses more graphics pieces, not more logical shot records. |
| Current four-orb group | Four of the ten primary slots: `9060..9090` | Current `3481` initializer; no added actor pool. |

On arrival, `27AD..2809` transfers an entering actor into its assigned
background record and clears its primary activity/output. Conversely,
`32EE..332D` transfers a background actor into a primary attack record and
clears the old record. These are two representations of the same target,
not permission to add ten enemies to a full 36-enemy wave. The 46 record
addresses must not be advertised as a supported 46-enemy scene.

Background movement is cheaper and different: `23C3..23E0` advances shared
angular/radial offsets; `23FC..240E` applies them to active backgrounds.
`30DB` staggers their artwork update by frame phase. The special path `4816`
also operates through three saved background logical/output pointers, so
not every moving non-primary object is just a stationary formation member.
Its species identity and complete coexistence limits are not established
by this assessment. `4516` explicitly borrows primary `90A0/9858` and owns
its update while `915E` is set; that record is not universally spare.

The ordinary attack allocator deliberately reduces concurrency in dense
waves. Without a pending orb reservation, `32C6..32E1` allows:

| Total counted population | Primary slots searched for ordinary release |
| --- | --- |
| 36 | 3 |
| 34–35 | 4 |
| 32–33 | 5 |
| 30–31 | 6 |
| 28–29 | 7 |
| 26–27 | 8 |
| 24–25 | 9 |
| 22–23 | 10 / 9 respectively |
| Below 22 | 10 |

For populations 22..36 this is `floor((36-population)/2)+3`.
Nova's pending-orb branch instead searches only the first five slots,
reserving `9060..9090` for up to four orbs. These are allocation allowances,
not promises of that many live attackers regardless of timers or other
owners. Chance-stage 40-target totals are four sequential ten-target batches,
not 40 simultaneous routed enemies.

## What the sprite limit actually means

The pinned MAME driver, `docs/references/mame/gyruss.cpp`, maps hardware
sprite RAM at Konami `4040..40FF` and draws 48 four-byte records. Its sprite
layout is 8x16. Primary enemies can use two adjacent pieces; the ship,
paired shots, effects and other objects also consume pieces. Tile-based
warning indicators do not allocate these sprite records.

The native Konami program multiplexes those records:

- `F48B/F4E4` initially fill up to 48 records from the previous prepared queue.
- The main IRQ paths interleave coordinate/queue work with `F695/F6EE`.
  Each emitter scans the same hardware record window and tests current
  scanline plus stored Y for carry before reusing a record. Each invocation
  copies at most 14 new pieces, not 14 enemies.
- Queue builders select one of four buckets with coordinate `Y & C0h`.
  Alternating queue banks start at `6400` and `6500`, with 64-byte bucket
  spacing and one count byte per bucket. These are native raster coordinates;
  the upright game's ROT90 display rotates their apparent orientation.
- `F135..F156` and `F202..F223` clamp bucket counts to **23, 41, 41, 23
  pieces**, in increasing bucket-address order. These regional caps explain
  why concentrating objects can lose output before a distributed scene does.

Those caps are not four independently guaranteed on-screen budgets. Queue
generation happens before the count clamps, and the bucket storage itself
is finite. Appends must be checked before clipping; a late count clamp is
not protection against overwriting an adjacent bucket. Actual emission also
depends on available raster time and resident-record reuse. Nor does the
MAME drawing loop establish an electrical per-scanline pixel limit for a
physical board. No single whole-screen enemy count follows from this trace.

## CPU budget and what remains to measure

The latest recorded four-orb validation has a largest observed main NMI of
**16.243490 ms**, against a **16.5000165 ms** deadline, with no observed
nested NMI. The difference is about **0.257 ms**. That is an aggregate
observed peak, not specifically a maximum-density gameplay frame, and it
does not mean every gameplay frame has only that much spare time. Conversely,
it is not evidence that arbitrary additional route/collision work will fit.
See `FOUR_ORB_PROGRESSION_VALIDATION.json` for scenario-specific results.

Before declaring a higher concurrency setting supported, instrument the
exact candidate package and measure primary/background owners, raw bucket
appends and counts, emitted pieces, missed/clipped output, main NMI duration
and Konami raster completion. Exercise maximum firing, player paired shots,
orbs/special objects, explosions, every entrance/direction/bin, higher loops,
death, two-player turns and stage transitions. Include concentrated scenes,
not only evenly distributed ones. Compare against the current source-built
baseline and inspect flicker and input response interactively.

That establishes an emulator-tested operating envelope. Physical board
timing and display behavior still require board validation before claiming
the corresponding density is suitable for hardware.
