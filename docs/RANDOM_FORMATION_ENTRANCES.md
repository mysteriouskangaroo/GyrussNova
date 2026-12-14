# Random formation entrances and warnings

Regular and chance formations choose one shared256-angle rotation and angular
reversal. The normal/X/Y wave transforms, native stream spacing, launch order,
actors, radial routes, scoring and bullet limits remain. Secondary3623 entries
retain their existing geometry and waits and do not get this warning.

## What the player sees

A small amber formation miniature appears at each entry source, with a clear
outgoing arrow. The miniature uses clear enemy dots rather
than the previous tiny route scribble. The layout families are a column, curved
sweep, fan, zigzag, pincer and central crossing. Rotated/repeated instances share
a visual meaning;48 catalog entries do not imply48 unrelated symbols.

Outer markers sit on the first visible entry footprint at the screen edge.
Center markers sit on each actual route at its first outward24px crossing,
farther out than the8px spawn. Enemies pass through these separate yellow gates.
Their positions and arrows follow the route, not the initial angle or a fixed
central badge. Coincident or adjacent
markers stagger into separate rows in the same compact source badge, so
one arrow cannot hide its partner. Earth still shows its separate entry sources.
A compact fan gets one cluster cue, rather than an icon for every enemy.

Each stream normally uses16x8 pixels in two background cells. The board's8px
tile grid limits placement precision. The live test requires intersection with
the **native sprite footprint at the outer entrance or inner gate**, including its centering attribute and
independently wrapping halves. It does not compare the warning to an arbitrary
orbit or to its own position table. Priority bit4 remains clear: enemies,
player ships and bullets render over warnings. No full path or filled panel is
painted through gameplay.

## Outgoing arrows

Each formation has a measured outgoing-direction profile. The generic
heading approximation has been removed. In particular, the Neptune fan used
on stages1-3 curves outward: its cue now has a curved stem, including the
left/right and top/bottom reflections. A straight cue hid that behavior.

The heads now have16 upright bearings, at22.5-degree steps. The same emanation
symbols remain. An open curved stem shows the first turn's clockwise or
counterclockwise sense. These8x8 arrows describe16 movement frames after the displayed crossing,
about a quarter second, rather than every later loop or reversal in the route.
Some inner routes reverse before the gate; their curve sense is calibrated
at that crossing rather than inherited from the initial heading.
The full path remains available in the development replay viewer.

`tools/analyze_formation_paths.py --calibrate` replays source-built native route
and projection data for15360 configurations: every stream,64 fine angles,
both route signs,both chance frame costs and retained fractional phases. It
fits one signed offset per formation in11.25-degree units. The shipped head
must stay within30 degrees of the actual16-frame Cartesian displacement;
the current fitted maximum is24.641 degrees. This replaces the former45-degree
bound against an8-frame, sometimes very short, displacement.

Foreground54F8 reads the packed profile at9B04. Bits7-3 hold the measured
low-route offset; bits2-0 hold one of six emanation families. Routebit7 negates
the offset and the curve sense together. Adding the offset to the forecast's
actual outer-entry or inner-gate angle composes it with random rotation, wave reflections
and cocktail orientation. The code no longer guesses from the first heading.

The48 packed bytes are at03F8;16 base arrow codes are at551D. Base+1 selects
the counterclockwise version. The six unchanged emanation codes are at552D.
NMI publication decodes the family once before capturing the background cells.
All32 arrow glyphs and six shared emanations fit within the same56 owned codes,
896 allocated tile bytes, existing chips and48 mapped RAM bytes.

`tools/analyze_formation_paths.py --replay` executes complete native26CF paths
for all456 actor records plus72 reflected opening actors. Every movement frame
is compared with the independent fixed-point model, through entry termination.
The resulting `src/gyruss-nova/build/formation-path-review/index.html` plays all
48 formations and exposes their later turns. It is a local development artifact;
the physical ROM has no viewer, Lua or emulator dependency. The live gameplay
observer independently compares displayed arrow heads to16 actual movement
updates, including all three opening stages.

Warnings last90 frames, about1.5 seconds, with the same90 frames added to
primary entry waits. Native
intra-group waits, actor counts, radial motion and later route logic remain.

## The placement error this replaces

The old code rounded the **initial launch angle** to32 sectors and placed an
outer marker96px from the center. Native actors change angle while off-screen,
so this marked a later orbit location rather than their entrance. The old
initializer test compared that same wrong table to itself.

The source follows outer routes until first visibility and inner routes until
the first outward parameter<=168 crossing. That crossing has native radius
24..25px; projecting the gate at24px differs by at most1px, within the native
sprite footprint. The64-movement forecast bound remains enforced.
`3581` starts radiusFF; Konami1's E000 table maps that to8 screen pixels.
Positive radial movement wraps it through00, which maps to180px outside the
screen. `26EF` selects heading/duration pairs; `4EDB` adds independent fixed-point
angle and radius increments. Regular entry uses native2x movement; chance entry
uses the retained alternating1x/2x updates and route clocks. The native E400/E600
signed-magnitude trig and renderer F2DC determine visible coordinates, including
culling and the two sprite pieces.

An important native detail:3581 **retains actor+02/+03 fractional phases**.
The forecast copies the real leader's fractions instead of assuming zero or
changing the actor. The second leader is selected at ceil(actor_count/2): actor5 for9/10 actors,
actor4 for8 actors, counting from zero. Inner pairs also require their actual
fractions because their new gates occur later along the native route.

## Scheduling and deterministic chance timing

`355E ->0320` chooses rotation/reversal once and composes wave/cocktail/storage
transforms into9B06/07. The initializer applies those same values. Primary waits
retain native spacing, with125percent chance spacing, plus the common90-frame
lead. Secondary waits retain their original interpretation.

The old foreground idle jump05F4 now visits53A1. A bounded forecast runs there,
**outside the frame-critical NMI**, using a scratch actor and native26EF/4EDB
helpers. While it is pending,26BE->565A holds primary entry countdowns. No enemy
route or player update is frozen after publication.

Chance motion must not be predicted by repeatedly sampling the real9400 during
this fast foreground work. A private simulated frame phase alternates instead.
The NMI dispatcher1136 publishes chance warnings on an even real frame. For a
scaled native waitW, first movement occursW+91 frames after publication, so the
forecast begins at parity`(W+1)&1`. Native extra-step entry0BC8 retains the actual
route-clock rules. This prevents a one-step error from selecting the opposite
edge when a sprite wraps.

NMI publication captures **every original background cell before any warning
write**, then draws all cells. This matters when two streams use the same or
adjacent cells. Cleanup restores only a cell that still contains that warning's
code and color21/2F. Native later writes win. Death/mode/stage cancellation and
expiry must leave no residue. No extra sprite, collision actor or bullet exists.

## Ownership and storage

All transient state stays in the same mapped48 bytes,9B00-9B2F:

- 00/01: group rotation/reversal;02/03: timer/owned-cell count.
- 04/05: measured direction/family profile and packed layout/storage flags;06/07: composed offset/sign.
- 08-0B: forecast radius, projection temporary, virtual frame, angle.
- 0C-0F: source-record pointer, pending state and bounded iteration count.
- 10-23: four five-byte saved-cell records.
- 24-2E: scratch actor, populated from the actual leader's retained phases.

Cold301B clears9800-9FFF;0471->5552 initializes ownership/pending before use.
No native data consumer was found in the static/live audits. Stack samples
remain above this state. Every consumed field is initialized before a group;
this state is transient, not a new per-player save area.

The catalog records each original formation and a proved storage equivalent.
Nineteen complete launch records are reused through an exact rotation/reflection
of another record. Build validation reconstructs every original record from its
alias and checks every primary table pointer. The secondary selector also reads
these pointers, so5399/047A/53FD/0428/04A0 compose its storage transform too.
All32 native secondary selections are tested in four wave phases and both
cocktail orientations, including original waits and retained fractions.

The retired records include previously embedded data1136-114E,3346-3361 and
4ABB-4AD9. Native execution ends before them or begins after them; the nearby
4AB3-4ABA appearance table is preserved. No code falls through those records.
All pointer readers are redirected, including secondary36BA roots. Additional
source-built direct-borrower and live ownership audits guard these allocations.

The56 assigned physical bank1 tile codes remain unchanged as an allocation.
They exclude all145 native logo/blank codes read from3398-345B and blank83.
Only their896 bytes in gyrussk.4 may change; unrelated tiles, sprite chips,
Konami1 chip and PROMs remain source-built canonical bytes. Diagnostics that
show every character naturally show the new assigned artwork.

The native shared-buffer copy remains240 sequential bytes,57 sequential bytes,
then15 strided bytes:312 total, same addresses/order/register results. Its counted
loops still add376 T-states. No extra populated chip, RAM, bank, CPU clock,
emulator driver modification or shipping Lua dependency is introduced.

## Integrity and regression requirements

The05F4 idle jump changes from05F7 to53A1. Its target-byte XOR remainsF2,
preserving the native0500-06FF title-block check. The affected0560-065F additive
check keeps its algorithm/failure branch and updates its1B81 compensation.
Unreachable0C97 balances the retained delayed chance sum. The established
5FB0 discarded low-ROM read balances the full-program sum. Native zero4F6F,
spinner XOR34FE, round-end checks and all conditional failure paths remain.

Run source-only unit tests, exact-package smoke, then:

- tools/test_entry_warning_origins.py: independent native route/projection
  replay against the physical Z80 forecast and outgoing-arrow helper, both
  directions/fine angles,both chance frame costs,nonzero retained fractions
  and poisoned unused scratch fields. Check arrow bearing against actual motion.
- tools/test_random_formations.py: all stage/batch/cocktail initializers,
  full-angle transforms, deferred publication, separated paired arrows, original
  background capture, overwritten cells, expiry/death and exact312-byte copy.
- tools/test_random_formation_routes.py and tools/test_three_warp_formations.py:
  complete paths, reflected/rotated motion and native vector results.
- tools/test_secondary_formation_aliases.py: all256 secondary setup combinations.
- tools/test_formation_assets.py: exact assigned art, preserved title and every
  unrelated chip, plus borrowed-byte checks.
- tools/test_formation_warning_gameplay.py, with and without--walk, plus--walk --full-fire: real input
  and the declared24-stage developer tour; actual outer-entry and inner-gate footprints,
  cleanup, all48 types/both directions, RAM/art ownership, integrity and NMI.

Retain the relevant firing, orb and no-fire/immediate-score chance regressions.
A native check failure, residue, wrong origin or missed NMI deadline blocks
deployment. The companion validation record binds tests to source/package
identities and the deployed member bytes. Emulator observations are not an
exhaustive physical-board timing or burn/install validation.

## Deterministic gates and dense-frame budget

The random choice supplies only the formation transform. Each warning is then
calculated once from that exact native route, retained fractional phase and
chance clock phase. Its location and arrow stay fixed for the preview. There
is no independent random marker position. For inner streams the emanation cell
is shifted into the actual24px crossing sprite footprint, so passing through
the adjacent arrow alone does not count.

The90-frame schedule exposed dense combat frames above16.5ms in two rejected
candidates.4F37 formerly called the complete4EDB lookup twice. It now calls it
once and jumps to4EF6 to apply the unchanged DE/BC increments a second time.
The native apply tail preserves those vector registers. This removes redundant
work while retaining angle, radius, final registers and documented flags.
All1536 vector cases, complete native paths and both upper-board tours must pass
before deployment. The gate tour follows the first surviving actor on the exact
stream route; a destroyed leader is never counted as a successful crossing.
The separate full-fire tour retains continuous shooting for timing coverage.

A difficulty8 bonus regression initially classified sound03 delivered at the
result boundary as a new results shot. The strengthened observer captures the
9543 FIFO at0C2A and watches actual enqueue stores as well as C100 delivery.
It proves that03 was queued during active play and drains before the jingle;
all three difficulties produce zero new result gun/tally commands. No shipping
sound code or sound ROM was changed to accommodate this observer correction.
