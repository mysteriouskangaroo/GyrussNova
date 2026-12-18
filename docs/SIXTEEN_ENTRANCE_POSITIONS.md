# Sixteen entrance rotations and regular formation symbols

Every regular and chance-stage formation now chooses a rotation from
`0,16,32,...,240` in the board's256-unit circle: sixteen positions22.5degrees
apart. The selector uses the native random sample's high nibble. Direction
still uses bit0, with the existing2-warps counterclockwise policy. Repeated
choices remain possible; this is not a shuffle bag. The actual group reuses
the warning's queued choice. Entrance rotation preserves counts and launch waits. The separate random-type
policy below normalizes regular group counts within the same identity pool.

These are whole-formation rotations. Native paired-stream offsets, wave
reflections and source-storage aliases still contribute to each actual origin.
The foreground follows each route to its inner24px or outer ship-orbit gate.
It does not place a marker at a destination or choose an unrelated screen point.

Regular symbols now distinguish ten types: one each for Neptune and the second
planet, then two each for Saturn,Jupiter,Mars and Earth. The variants follow
actual route groups (Mars16/17 versus18/19), rather than treating every batch
as a new type. Four previously reserved character cells supply the additional
symbols. Chance stages keep their six existing family symbols. Arrows continue
to convey outgoing direction. The same56 reserved tile codes, sprite pools,
48-byte warning state and physical ROM capacities are retained.

The two bearing corrections needed by the expanded rotation set are source
metadata: Neptune's native-speed regular cross uses40 instead of32 angular
units; Saturn's175% inner chance cross uses-40 instead of-48. Original
direction references remain separate. The old bin storage now contains the
two icon banks and their bounded lookup helper; native154C/154F borrowers and
overlapping integrity checks remain enabled.

## Geometry evidence

The focused source-built model passed for all48 types, sixteen rotations,
both signs, all active spreadsheet Entry/Bonus pairs, four chance clock phases
and both sprite centering modes. It covers1,308,622,848 retained-fraction cases
using101,735,808 exact integer-coordinate equivalence classes. Each class is
checked against every fractional value it represents; this is not random sampling.

A badge is an8px cell, so the proof requires a real sprite crossing that cell
and the outgoing arrow's30-degree bound at the same first-approach crossing.
The permitted search is at most3 frames around the first radial sample; the
measured maximum was1 frame. A later route loop cannot satisfy it. Maximum
arrow error was29.8057596degrees. This replaces the overly restrictive demand
that a rounded radial sample and a tile crossing occur on exactly the same frame.

Recorded model source: `02ebb3c0163314e8b21fb57444da4eed4f0eccc15b5b46d32fa2796014bead19`.
Recorded local archive: `e01dd8b81460c0c3a91c8162877aa5582a3c355e41f8746535bf4128b9dfc340`.
The bound report is `src/gyruss-nova/build/entry-bin-proof.json`.

The final physical-Z80 queue/forecast/render/release suite passes5,920 cases:
all16 choices and both signs for every type, all loop policies, independent
regular/chance selections, count normalization, cancellation, queued-pointer
reuse and the native settling-field transition. The physical origin/arrow
suite passes19,968 cases at every active speed pair. Encounter/API and
cold/warm bootstrap checks pass15,848 checks; the focused unit suites pass33.

A native-input loop2 tour releases28 groups on boards25/26/27/28/41/45/48,
covering regular, survival and chance play. It observes15 catalog sources and
15 entrance rotations, with zero resets and zero postboot writes into the new
helper allocation. It uses the existing developer board selector and normal
joystick/fire inputs, without supplying random values or formation state.

The final source is `0d3029e7782d251bef0ed6d107a05072ab50052e8a684b07e5e57ea29bbdd2ac`;
local archive `a3d93d0fb75fd770da24152c03c49a281a2dad5a72eaa99335239ab66143825f`.
All twelve chip images match the candidate used by the geometry/forecast proof.
The final archive separately passes the queue, encounter/boot and native-input
checks. Exact bindings and scope are in
[INDEPENDENT_FORMATION_RESULTS.json](INDEPENDENT_FORMATION_RESULTS.json).
These checks do not repair or qualify the pre-existing hardware-timing failure;
package smoke remains skipped and the installed archive remains unchanged.

## Independent random formation types

The user selected independent incoming groups. The authoritative workbook now
has twenty columns, with Random formations=No for loop1 and Yes for loops2..11.
The migration preserved the nineteen existing saved columns and added header
notes, Field guide text and Yes/No validation. There is no separate editing copy.

`random_formations` controls bit7 of density row byte2 and cache9EAD. Fixed-work
native RNG mapping selects one of ten regular route types, or one of the24
chance source definitions. Type selection samples separately from the sixteen
entrance rotations and direction. A queued selection is reused at actual launch.
Regular symbols follow the chosen type, including types borrowed from another
planet. Chance symbols retain their existing family artwork.

Enabled regular groups use nine actors; chance uses ten; survival still uses
six per incoming group. Totals remain36 regular,40 chance, or12+24 survival.
Each incoming actor retains its own source vector; the next queue cannot change
its movement. See [progression details](PROGRESSION_TUNING.md) for allocations,
normalization and the engine API. The build passes source assembly, fixed chip
sizes, native integrity checks and the focused execution checks above. Routine package checks and installed-ROM deployment stay skipped.
