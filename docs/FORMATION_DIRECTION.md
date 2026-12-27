# Formation direction

Each incoming group gets one direction for its primary outgoing sweep.
The workbook controls the rule for each loop.

| Random formations | Two warps | Three warps, one warp and bonus |
| --- | --- | --- |
| Yes | Random | Random |
| No | Counterclockwise | Random |

Random directions can repeat. Once a randomized wave uses a planet,
all formations from that planet are unavailable in both directions
until death or the next wave.

A direction describes the first stream's outgoing sweep at its original entrance,
in the upright playfield. Some inner routes turn before reaching that entrance;
their initial movement at the center is not the reference. A formation may
subsequently turn, cross the center or change its angular direction. This rule
does not replace its whole path with a circular orbit.

Paired formations keep their native relationship: a second stream can sweep in
the opposite direction. Each entrance retains its own arrow. Counts, launch
spacing, movement speed, firing, scoring and later autonomous enemy AI retain
their existing rules. Warnings still add no launch delay.

## Reusable option

`tools/entry_formations.py:direction_reversal` accepts `clockwise`,
`counterclockwise`, or `random`, alongside the existing normal/X/Y/XY reflection
choice. It derives a whole-batch reversal from the formation's measured outgoing
profile and first route, accounting for the selected wave reflection. Rotation
of the entrance does not change handedness. `preview(..., direction=...)` uses
that same authoring option; `reverse` supplies the sampled bit in random mode.
No new formation needs a separate copy of its paths for each direction.

The batch queue calls `src/gyruss-nova/asm/warnings/direction.asm` once
per preview. For ordered groups D holds the stage index within the loop.
For random draws it holds the source table page (51 or 52 hex). Masking
with 43 hex gives 1 only on an ordered two-warps stage. That case uses
the catalog's outgoing profile. Every other group keeps the direction bit
from the entrance sample, independent of the shape draw.

The decision precedes wave/cocktail/storage composition. The foreground warning
forecast and the released actors reuse the same queued transform, with no new
random sample at release. The secondary native `36BA` entry selector retains
its original behavior and does not use these warning rules.

## Storage and verification

The physical chips and the existing48-byte warning allocation are unchanged.
To fit the once-per-batch selector at `422B..4250`, the native19-row parameter
pointer table at `41DF` now stores two words per row. In every canonical row,
the old second and third pointers were identical. `417E..4180` computes four
bytes per row, and `418E..4190` caps later phases to1, while preserving the
native phase counter update and all15 parameter writes. No parameter record
or firing rule is changed. The source-built canonical table remains the
comparison reference; runtime parameter fixtures cover all256 board indices,
all19 selected rows through native difficulty/DIP combinations, and later phases.

Tests cover both direction choices and all four entrance bins for each regular
formation, the forced rule independently of the random direction sample, both
cocktail sides, queued/released route agreement, warning arrows, retained
paired geometry, native waits and cleanup. Full gameplay tours must still
cover all48 types, all three opening waves, native integrity returns and the
unchanged16.5000165ms interrupt deadline. Emulator measurements do not establish
physical-board timing or suitability to burn and install.

The picker and direction selector span the three main Z80 chips. The
[earlier validation report](FORMATION_DIRECTION_VALIDATION.json) covers the
original ordered direction policy.

The [outer-warning adjustment](WARNING_ORBIT_AND_CLEANUP.md) moves its marker
farther along the existing path, to the ship orbit. `direction_reference_clockwise`
retains the original direction reference independently of `arrow_offset`, which
now describes movement from the displayed crossing. A path may turn between
those points; moving an indicator must not flip the actual enemy formation.
