# Formation direction

Entrance position and angular direction are separate formation choices. Every
planet uses the following rule on every loop:

| Displayed wave | Entrance position | Primary outgoing sweep |
| --- | --- | --- |
| 3 WARPS TO GO | Random, four proved bins per formation | Random, as before |
| 2 WARPS TO GO | Random, four proved bins per formation | Counterclockwise |
| 1 WARP TO GO | Random, four proved bins per formation | Random clockwise/counterclockwise |
| Chance stage | Random, four proved bins per formation | Random, as before |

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

The current shipping wave policy lives in
`src/gyruss-nova/asm/warnings/direction.asm`, called once from the batch queue.
Its three-byte mask is derived from the regular catalog's outgoing profiles
and is checked by the build against the reusable authoring function. It fixes
raw `960B&3 == 1` to counterclockwise; the other phases retain random bit0,
independent of entrance-bin bits6/7. Changing that runtime policy requires an
assembly edit, build and gameplay checks; it is not another field in the
per-loop movement/fire JSON yet. The authoring helper also supports clockwise
for subsequent rule changes.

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

Only physical main-Z80 chips `gyrussk.1` and `gyrussk.3` change from the
validated progression foundation. Sound, graphics, PROMs and the Konami-1
image are unchanged. The source/package evidence is recorded in
[FORMATION_DIRECTION_VALIDATION.json](FORMATION_DIRECTION_VALIDATION.json).


The [outer-warning adjustment](WARNING_ORBIT_AND_CLEANUP.md) moves its marker
farther along the existing path, to the ship orbit. `direction_reference_clockwise`
retains the original direction reference independently of `arrow_offset`, which
now describes movement from the displayed crossing. A path may turn between
those points; moving an indicator must not flip the actual enemy formation.
