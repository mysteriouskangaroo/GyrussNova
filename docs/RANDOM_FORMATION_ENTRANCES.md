# Random formation entrances and warnings

Current warning timing: [Formation warning schedule](FORMATION_WARNING_SCHEDULE.md).
Historical180/90-frame descriptions below are superseded.

Regular and chance groups choose one of sixteen evenly spaced rotations. Direction
is random except at2 warps to go, where the primary outgoing sweep is
counterclockwise. The source catalog defines the choices for all48 formation
types. Independent per-group route selection is separately controlled by
`Random formations` in the workbook. See [current implementation](SIXTEEN_ENTRANCE_POSITIONS.md).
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

A small amber emanation silhouette and curved outgoing arrow mark each entry
source. Ten regular route symbols, based on six layout families, distinguish column, sweep, fan, zigzag, pincer and
central crossing. Arrows have16 bearings and describe the first16 movement
frames after the marked crossing, including the first turn. They do not promise
the direction of every later loop. Paired entrances have separate arrows;
coincident/adjacent sources stagger into two rows of the same compact badge.

Outer markers now overlap the inward crossing of the ship's111px orbit.
The forecast follows the actual route to parameter40..44 before choosing the
marker angle; the screen-edge origin is no longer the displayed point.
Inner markers overlap the outward24px crossing, farther out than the8px spawn.
Enemies pass through the indicated source. Native outer actors briefly start
with radiusFF at the center before wrapping outside; that setup placeholder
is not their outer entrance. The native radius/trig tables, culling, centering
and independently wrapping sprite halves determine the actual footprint.

Each stream normally occupies two8px background cells. Priority bit4 stays
clear, so gameplay sprites render above cues. Capture all original cells before
any drawing; restore only cells still containing the cue's code and21/2F color.
A changed native glyph wins. On cancellation, a later color-only write is
kept while any remaining warning glyph is removed. Death and mode/state cancellation remove
owned cues without restoring stale background over new content.

Both cells must fit the visible224x256 screen, not just mapped video RAM.
The pre-centering horizontal clamp is200px; after the emanation's8px shift,
its right-hand arrow ends at223. The most extreme right-edge marker moves
one tile inward and still intersects the real crossing sprite. No arithmetic
or rendering work is added. See [visibility/title fix](WARNING_VISIBILITY_AND_TITLE.md).

## Earlier previews, unchanged releases

The next group is chosen during the current group's entry, or during the
native stage caption for the first group. Foreground geometry runs while
play continues. A separate current-cohort counter at9E98 tracks members that
have not yet appeared. Every real26CC->0461 appearance restarts9B2C. Once the
last member appears, the next cue publishes60 subsequent video frames later
(about one second). Long launch gaps cannot publish between pending members.

The last-enemy bonus call2A84->55FE sets the clock to1 before preserving the
native5D86 call. A ready cue publishes at the same NMI tail, alongside the
bonus. Existing explosion/award/slot-retirement delays remain; the warning
adds none. Missing enemies gives a longer preview, while fast clears chain
sooner. Death/mode/state changes cancel both unpublished and visible cues.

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

Two base angles in0..127 plus their opposites encode each set of four. IDs
i/i^2 share bin data. Each byte holds two4-bit angles in8-unit increments;
metadata bit2 optionally adds4 units. Random bit6 picks an angle, bit7 its
opposite. Random bit0 selects reversal independently.24 bin bytes occupy1540..154B and1550..155B, leaving borrowed154C=1F
and154F=29 exact. The catalog's entry_rotation_bins and entry_bin_bias are the
authoring source; tools/generate_warning_art.py reproduces both packed banks.

## Forecast and outgoing profiles

Foreground05F4->53A1 runs the bounded forecast through native26EF/4EDB helpers
outside the NMI. It follows each outer path until radius<45 and native visible
projection, or each inner path until parameter<=168 (radius24..25px), projecting
the latter gate at24px. The bound is64 movement frames. Only the scratch actor
is initialized with zero fractions. A private alternating phase models chance
reference motion; native0BBC still reads9400 and0BC4 retains route-clock rules
after the loop-tuning helper compaction (previously0BC8).

Per-formation profiles were fitted by tools/analyze_formation_paths.py
--calibrate. Signed8-unit offsets describe actual16-frame outgoing displacement.
Routebit7 reflects the bearing offset and curve sense; inner routes can turn
before the gate.24 packed profile bytes at03F8 encode48 entries,551D holds16
base arrow codes (base+1 for the other curve),552D the six emanations.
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
- 06/07: composed transform;08..0B: projection/reference-frame state.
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

See [Formation direction](FORMATION_DIRECTION.md):2-warps queues now choose
the primary counterclockwise outgoing sweep, while1-warp queues randomize
both entrance and direction. Three-warps and chance direction stay random.
Paired streams retain their relative choreography and individual arrows.


## Current outer orbit and reset implementation

See [Orbit warnings and death cleanup](WARNING_ORBIT_AND_CLEANUP.md). Both
marker types now center the emanation inside its own predicted crossing sprite.
The native ship orbit supplies the outer radius; the old first-visible edge
rule and its45-byte radius-table copy are retired. Four source-proved entrance
bins still apply, with the Earth regular21/23 pair now using0/64/128/192.
Outer arrows were recalibrated at that later crossing. The initial formation
direction reference is retained separately, so this UI adjustment preserves
the existing2-warps direction rule and all enemy paths.

Runtime reset56E7 erases before raw048F clears ownership. NMI56DE drains the
sound FIFO once; direct resets do not. Cold0471 intentionally uses raw048F
without reading warning records before301B initializes their RAM.
