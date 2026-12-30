# Random formation entrances and warnings

Current warning timing: [Formation warning schedule](FORMATION_WARNING_SCHEDULE.md).
Historical180/90-frame descriptions below are superseded.

With **Random formations** enabled, each combat, survival or bonus wave
draws four different source planets. A group can use any eligible formation
from its planet. Its direction is random. Death or a wave change makes
all six planets available again.
See [entrance positions](SIXTEEN_ENTRANCE_POSITIONS.md).

A whole group shares its transform: paired streams, spacing, launch
order, radial routes, counts and normal/X/Y wave reflections remain intact.
Secondary3623 entries keep native geometry and do not get random warnings.

## Later-planet live check

`python tools/test_late_planet_entrances.py --delay 0` and the same command with
`--delay 37` observe all four main formation releases on each regular Jupiter,
Mars and Earth wave (boards13..15,17..19,21..23). They use the existing developer
selector and native joystick/fire inputs. They do not supply random values or
write entrance state. The observer checks the actual first actor's initialized
angle/route against the sampled transform and source catalog.

On source build `c58083821fc6`, both runs passed:72 launches, with different
positions on all nine waves. No late-planet exception disables randomization.
That historical build used rotations0/64/128/192 (four90-degree choices);
the current source uses0/16/.../240 for every regular and chance type. Jupiter/Mars
use inner entrances close to the center, making rotation less visually obvious;
Earth rotates its paired outer streams as one formation. This check does not
establish uniform random probabilities or replace crossing/timing validation.
Results are `build/late-planet-entrances-0.json` and `-37.json` under the variant.

## What the player sees

The amber tile sketches the main bends of the selected route. There are
ten regular and twelve bonus [route diagrams](FORMATION_PATH_REVIEW.md).
Arrows use 16 bearings to show the first 16 movement frames after the marked
crossing, including the first turn. Paired entrances have separate arrows;
coincident/adjacent sources stagger into two rows of the same compact badge.

Outer markers show where ships cross the player's orbit. The forecast
follows the route to parameter 40 through 44. It ignores the brief
radius-FF position used to initialize an outer ship at the center.

For center formations, the arrow marks an early outward crossing. The
selected route sets the distance even when it appears on another planet.

| Formation | Distance from center | Native movement tick |
| --- | ---: | ---: |
| Mars regular | 15 px | 17 |
| Jupiter Low Curl (open D) | 15 px | 25 |
| Jupiter High Curl | 16 px | 28 |
| Neptune regular (paired) | 19 px | 32 |
| Saturn bonus (paired streams only) | 19 px | 51 |

For Low Curl, the arrow stays on the crossing tile. The open D sits
one tile behind the arrow in the direction of travel. In the lower half,
clockwise ships travel left, so the D sits to the right. Counterclockwise
ships get the opposite layout. The sides reverse in the upper half.
The regression checks follow the ship for the next 16 movement steps
to catch cases where it crosses back toward the D.

Mars ships turn about 21 degrees between the 16-pixel and 24-pixel
crossings. Waiting for the latter put the marker too far around the bend.
Paired streams need enough space for two arrows and two symbols. Moving
both Neptune arrows to 16 pixels could push one off its ship when the
game separated overlapping symbols.

## Gold pulse and firing alignment

The frame counter at `$9400` switches every visible symbol and arrow
between the two gold shades every eight frames. Aiming and firing leave
the pulse unchanged. The arrow describes travel over the next 16 native
steps.

The forecast bearing and actual ship bearing differ by at most one angle
step (1.40625 degrees) at center crossings and three steps (4.21875 degrees)
at the outer orbit in the current configuration. These limits apply before
8-pixel tile placement. The proof checks sprite overlap separately in both
centering modes, including the adjustment between paired symbols. Use
`python tools/test_entry_bins.py --nova-model` to repeat it with the current
build. Shot timing, intervening targets and double-shot spread still matter.

`python tools/test_jupiter_aim.py` checks both possible crossing bearings
for all 256 combinations of Jupiter and Mars group, rotation and reflection. It supplies
the crossing pose, runs the packaged launch and projectile movement,
and tests the collision at the crossing without intervening enemies.

Each stream normally occupies two 8px background cells. Priority bit4 stays
clear, so gameplay sprites render above cues. Capture all original cells before
any drawing. Restore only cells still containing the cue's code and 21/2F color.
A changed native glyph wins. On cancellation, a later color-only write is
kept while any remaining warning glyph is removed. Death and mode/state cancellation remove
owned cues without restoring stale background over new content.

The arrow marks the crossing for every regular and bonus stream. The
foreground starts at the projected horizontal center (111 + X). On
the outer left arc, fractional movement can change the crossing by a
few pixels. Before rounding to tiles, the forecast subtracts 3 pixels
at x=8..39, subtracts 1 at x=40..63 and adds 1 at x=64..85. It places
the arrow on the resulting tile and the symbol on the nearer side. At either edge the
shape stays inboard. The two tiles stay in visible columns 2 through 29,
below the top three HUD rows. Paired streams each make this choice.

While the cue is pending, bit 14 of the left tile address records whether
the arrow goes on the left. The renderer clears that bit before reading
video RAM and saves both cells in screen order. The normal cleanup path
still sees plain addresses. No additional tiles or sprite slots are used.

## Earlier previews, unchanged releases

The game selects the next group during the current entry or, for the first
group, during the stage caption. The foreground calculates the marker while
play continues. The counter at `9E98` tracks ships that have yet to appear.
When one or fewer remain, the next symbol and arrow can appear together.

The first draw starts the [four-second warning timer](FORMATION_WARNING_SCHEDULE.md).
The last-enemy bonus cannot restart it. A quick clear can shorten the preview.
The warning disappears when the new group appears or play is interrupted.
Neither the timer nor the forecast can hold up a launch.

Asteroids exclusively use9E20 /9E90 and their own interval. They no longer
hold a native entry slot or wait for a formation population. Native stage
eligibility, chance veto, lethal collision, wave-end waiting and cleanup remain.
The beam does not gate this warning clock. See
[the current schedule and tests](FORMATION_WARNING_SCHEDULE.md).

Native3530 still waits for the primary entry slots to become free, including
early kills. Actual allocation reuses the queued choice, without rerolling.
Regular and chance launch waits follow their separate per-loop spacing settings.
The former additional90-frame warning delay and pending-forecast wait gate
are removed. Native357D->5CA6 emits appearance command6 on the allocation
frame, never when the warning first appears. Very fast clears can reduce the
available preview time; enemies are never delayed to guarantee a minimum.

NMI tail5C1F->1136 tries to queue one group, gates ready results, updates
ownership, then retains native sound draining5C22. Eligibility requires live
playerFF, gameplay mode3, pending native groups and caption/count-in/play
states5..7 or15..17. The next batch pointer is computed using a temporary960D
increment restored within the same exclusive NMI. Preview creation does not
allocate actors, change91FE/913E/populations, or enqueue sound. Own next-group
catalog ID9B2F keeps paired prediction separate from the currently running batch.

## Why discrete positions make the forecast reliable

3581 deliberately retains live actor+02/+03 fractional positions. Those values
can change before a queued formation is released. Chance entry also uses the
native global9400 alternate1x/2x clock, whose future phase depends on release.
The fix preserves both. It does not rewrite live fractions or change movement
timing to make a forecast match.

Instead the foreground uses zero virtual fractions and one fixed alternating
reference clock. Each allowed rotation has been proved to keep that cue on the
actual sprite footprint for every256x256 retained fractional combination,
both chance phases, both signs and both centering modes. Four positions per
formation allow randomization without the wrap/rounding ambiguities of arbitrary
angles. Most choices are evenly spaced; shapes needing stricter positions have
their own bins. Regular wave reflections and cocktail orientation compose with
the same choices. Paired-source staggering is included in the proof.

tools/test_entry_bins.py generates vector trajectories from canonical source
builds and runs the exhaustive C# projection/footprint validator. The current
62914560 phase cases all pass, with maximum arrow error18.435 degrees against
actual16-frame displacement (required bound30). Physical-Z80 prediction tests
and observed live crossings remain separate requirements.

The former bin tables at 1540..154B and 1550..155B now select regular and
bonus tiles respectively. Borrowed bytes 154C and 154F stay intact. The low
three profile bits select a slot and layout bit 2 adds four. For bonus
IDs 40..47 the start selector clears the row offset first, so their icons
occupy slots 0 through 7. The bank comes from the active game mode and the
slot comes from the queued formation. Run `python tools/generate_warning_art.py`
to regenerate the tables and graphics from the source pixel maps.

## Forecast and outgoing profiles

Foreground05F4->53A1 runs the bounded forecast through native26EF/4EDB helpers
outside the NMI. It follows outer paths to parameters 40 through 44.
For center exits, icon bits 1 and 2 are both clear on paired streams.
They stop at parameter 186 or below and project at 19 pixels. Among single
streams only High Curl has a negative unreflected offset. It stops at
parameter 202 or below and projects at 16 pixels. Low Curl and Mars stop
at 207 or below and project at 15 pixels.
The forecast is bounded at 64 movement frames. Only the scratch actor
is initialized with zero fractions. A private alternating phase models chance
reference motion; native0BBC still reads9400 and0BC4 retains route-clock rules
after the loop-tuning helper compaction (previously0BC8).

Per-formation profiles were fitted by tools/analyze_formation_paths.py
--calibrate. Signed8-unit offsets describe actual16-frame outgoing displacement.
Routebit7 reflects the bearing offset and curve sense; inner routes can turn
before the gate. The 24 packed profiles at 03F8 cover 48 entries. The 16
base arrow codes at 5525 use base + 1 for the opposite curve.
The same56 owned bank1 codes occupy896 bytes in gyrussk.4. All145 native
logo/blank codes, unrelated graphics, sprite chips, Konami1 and PROMs remain.

tools/analyze_formation_paths.py --replay executes all456 actors plus72
reflected opening actors through native26CF, comparing every movement frame
through path termination with an independent fixed-point model. Its local
viewer is development evidence, not a shipping ROM dependency.

## Hardware ownership and integrity

Transient state stays within the existing48 mapped bytes9B00..9B2F:

- 00/01: selected rotation/reversal;02: queued flag;03: owned-cell count.
- 04/05: profile and packed origin/layout/storage/bin-bias flags.
- 06/07 hold the composed transform. 08..0B hold the projection, with 09 for the first of two bearings and 0B for the last or only bearing.
- 0C..0F: record pointer, pending state, forecast bound.
- 10..23: four five-byte saved background records.
- 24..2E: virtual actor;2F: own next-group actor count. Virtual+08 (9B2C)
  is not consumed by26EF or4EDB and holds the forward display counter.

Cold301B clears9800..9FFF;0471->048F clears ownership/pending on initialization.
No extra actor, projectile, sound chip, sprite record, RAM bank or populated
EPROM is introduced. Three8KiB main chips and the encoded8KiB Konami1 remain.
The312-byte output copy retains all addresses/order and529 extra T-states in
its counted loops; dense-frame NMI measurements must stay below16.5000165ms.

Twenty catalog records use proved rotation/reflection storage aliases. Primary
and secondary pointer tables are guarded, and all256 secondary phase/side
combinations retain original geometry, delays and fractions. Retired records
include1136..114E,3346..3361,4ABB..4AD9 and formation27's1540 record. Preserve
nearby art4AB3..4ABA and borrowed154C/154F. Vector padding004F..005F is audited
code storage;0060..0065 remain native05C9 XOR inputs. No NMI vector changes.

All integrity algorithms and conditional failure paths remain.1550..164F now
uses a recalculated expected operand at2E37; its loop/source/count are guarded.
The overlapping1556..15D5 sum stays6C through unreachable155C:1FF3 uses it to
derive the resume state.2E37 also lies in405C's XOR2DED..2EEC; its expected ADD
operand4067 is recalculated, retaining JP NZ0192. Both are checked at build time.
The first failed candidate selected an invalid resume state; a second hit that
XOR's failure path after the first stage. Neither was deployed.
05F4's target XOR/title check,1B81 attract compensation, unreachable0C97 chance
sum and34FE spinner XOR compensation, and discarded low-ROM read5FB0 preserve
the existing overlapping checks. No protection branch is disabled.

## Validation and limits

Require source unit tests and exact-package smoke, exhaustive bin proof,
physical-Z80 origins/arrows, queued initializers/native waits/cleanup, complete
route replay, secondary aliases and assigned-art checks. Ordinary real-input
play and separate24-stage gate/full-fire tours must cover all48 types, both
directions, all three opening waves, actual sprite overlap, displayed arrow
direction, native release/sound coincidence, no resets/RAM conflicts and the
NMI deadline. A destroyed actor does not count as a successful crossing.

Retain firing/orb/chance movement and immediate-score regressions.4F37 reuses
the vector from one4EDB call and jumps4EF6 for its identical second increment;
require1536 vector/register/flag cases and native4EC5 diagnostics. Bonus sound
observers track the exact pre-result FIFO prefix, rejecting new result gun/tally
enqueues and gun delivery after the jingle starts. Warning work changes no sound
ROM or scoring behavior.

docs/RANDOM_FORMATION_ENTRANCES_VALIDATION.json binds evidence to source,
tested archive and deployed member bytes. Final deployment uses the normal
builder, preserves the pre-build backup and checks the exact installed archive.
These emulator observations do not establish physical-board timing or that an
image is ready to burn/install. Interactive play remains the next UX check.

Forward-clock code fits existing owned regions by sharing mode/player/state
eligibility, removing the duplicate transform composition, and using the
algebraically identical column address `(0x2100 + column)*4`. The second
foreground prediction needs no separate pending2 marker: the foreground cannot
reenter itself, and NMI publishes only pending3. The native output copy, actual
movement, live fractions and sound chips are unchanged.

Queue eligibility uses the native960D<4 batch bound directly. Native9601 is
initialized positive by0E0A/0E71/2ED1; its zeroing writes35E6/3615/361F occur
after960D reaches4. Secondary3625 sets it positive with960D still4. The shared
mode/player/state check excludes transitions. Thus the former additional9601
read was redundant for preview allocation; native gameplay readers are intact.

## Direction by wave

Only ordered two-warps stages force the primary sweep counterclockwise.
All other groups choose clockwise or counterclockwise independently.
Paired streams retain their relative choreography and individual arrows.
See [Formation direction](FORMATION_DIRECTION.md).

## Current outer orbit and reset implementation

The [orbit and cleanup notes](WARNING_ORBIT_AND_CLEANUP.md) describe the
earlier shape placement. The arrow now marks the first crossing. The
source model requires both tiles to overlap the ship in both sprite
alignments on that exact tick. Run `python tools/test_entry_bins.py --nova-model` for the
Nova-only model across all 16 rotations, reflections and retained fractions.

Earth regular batches 1 and 3 use a half-turn offset. The signed byte
for -128 reflects to +127 so the mirrored route keeps the opposite curve
while selecting the same half-turn bearing at the available rotations.
The sweep policy and the enemy paths are unchanged.

Runtime reset56E7 erases before raw048F clears ownership. NMI56DE drains the
sound FIFO once; direct resets do not. Cold0471 intentionally uses raw048F
without reading warning records before301B initializes their RAM.
