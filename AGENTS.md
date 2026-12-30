# Gyruss Nova project instructions

## Mars approach must preserve lives

Native4B68 dispatches planet rendering through4B70; Mars4CCA adds
C0+sum06E0..07DF to9600. That delta must be0: require sum40 and preserve the
entire native loop/store. Score/HUD edits previously made it18 hex, silently
adding24 lives before the bonus; Earth's next HUD draw exposed the change.
Build compensation at unreachable07DB follows JP0796 and precedes fixed
chance-star code07DD. Preserve the compact score-letter lookup and public
07BC/07BD entries. Run the life fixtures, score-width rendering and
tools/test_mars_lives_gameplay.py after changing this range. Its --before
option reproduces0->24 with the preserved complete source-built archive.
Canonical analysis/source and all six planet Ghidra dispatch entries are
recorded; see docs/MARS_LIVES_FIX.md. Never remove the native integrity path.
tools/test_planet_lives.py additionally checks all six handlers through the
actual4B68 dispatcher, all256 counts, both players/orientations and later
loops. The preserved faulty source-built package changes lives only on Mars;
the corrected package preserves them on all six. Keep this broader regression.

## Full-range physical checksum compensation

The current builder preserves the native physical sum FEE8 using 257 existing,
non-executed padding bytes: FF54-FFEF plus 101 bytes in reviewed gaps after
helper terminal instructions/pointer data. All 16-bit corrections now fit
because 257*255=65535. The older 156-byte-only notes below describe the previous
allocation and are superseded for checksum compensation by
[CHECKSUM_COMPENSATION.md](docs/CHECKSUM_COMPENSATION.md).
Preserve the exact ranges in tools/capacity.py, their terminal/table guards,
assembly assertions, all bootstrap DATA/code FD00-FF53 and native diagnostics/
vectors. Never compensate over executable instructions or change tuning to
make a checksum fit. Continue the normal source reassembly and structural
verification flow; retain the existing hardware timing/deployment block.

## Hovering-ring collision coordinates

590E's six single/paired callers share5AE6. Parked views from23B0 use
native3760 radius plus9476; select the twelve-identity ring after subtracting
that SAME displayed radial displacement from the shot. Preserve H=bearing,
L=raw shot radius and DE=angular bounds: a parked miss falls through to
5B53/5B66, where routed-target collision still needs raw L. Keep ring identity
order, single/paired angular tolerances and enemy-shot/ship collision unchanged.
The13-unit parked band[-6,+6] covers5-unit shots against1-unit opposing ring
motion between alternating checks. The fixed11-unit selector missed visible
targets and could cross an entire band between checks.5AE6..5B52 now contains
the selector, asteroid interception and shared native ring setup;5B53/5B66
stay fixed.

Run `python tools/test_hovering_collision.py`, not only static-target fixtures.
It executes the real full mover/parked update before collisions, all36 parked
identities, native oscillator phases, fixed-bearing projectile travel, real
score commits and nearby angular/radial misses. Its `--before` option must
reproduce missed hits in the preserved source-built faulty image under
src/gyruss-nova/build/collision-hover-before/2b09876855ff. That bug also
reproduces before native-speed dispatch; actor-only equality did not test it.
Run formation/private collision and capacity fixtures as well. No extra scans,
actors, clocks or RAM are required, and hardware deployment remains blocked.

Asteroids absorb player shots before the parked/routed enemy checks.5B0A
tests the dedicated9E20/9E90 object in constant time, preserving both register
banks and IX/IY. Only FF activity blocks. Return F0/NZ to the six existing
single/paired callers so normal projectile cleanup consumes the volley; never
mark the asteroid dead or enqueue an enemy score/formation kill. A paired
volley loses both pieces, as with an ordinary hit. Keep native asteroid motion,
spawn/cooldown, ship collision and ownership unchanged. Run
`python tools/test_asteroid_shots.py` for hit/miss bounds, all three volleys,
native asteroid/projectile travel, enemy shielding and actual score isolation.

## Native-speed fast dispatch

When Entry, Enemy and Bonus are all100%, SPEED_ACTOR atA6BB masks out Fire
bits withCF and takes native FF/FE dispatch directly through0BEC..0BFB.
It still clears SPEED_EXTRA; SPEED_FRAME still computes every reference
clock, and9400 remains the real frame. Fire presets must not disable this path.
Scaled settings retain complete native actor updates, all route/turn/entry
timers, one real-frame fire opportunity and restored9400/EXTRA. The shared
helper returns for activity belowFE, uses252A for FE startup/orb state, and
2540 for FF state. Do not bypass FE7/8 or assume every FF/FE actor is an entry.
These16 bytes reclaim padding after0BE9's unchanged JP1EA0 spacing trampoline;
no extra physical ROM/RAM, actors, shots, clocks or per-frame scans.

Run benchmark_native_speed.py against a preserved source-built archive,
test_motion_clock.py (including valid FE orb shape/countdown fields),
test_capacity.py, collision, warning/fire/spacing fixtures and original-clock
live profiles. At100% identical entry fixtures save about80us regular/53us
chance per actor. Scaled settings add roughly15..24us per actor; this is NOT
an acceleration fix. The measured live100% over-budget returns fell37->24
(loop1) and105->39 (loop4), but peaks/nesting still fail the hardware target.
Do not deploy/export or claim every frame faster. Exact evidence and limits
are in [NATIVE_SPEED_FAST_PATH.md](docs/NATIVE_SPEED_FAST_PATH.md).

## Active warning scheduler and asteroid ownership

The current policy replaces lead-time prediction with a capped visible lifetime.
Show the next queued cue when the outgoing group's penultimate enemy appears;
remove it within the tested151-video-frame budget(2.4915s), or sooner
when the next group appears, death/READY or a mode change cancels it. Regular
and chance stages use the same rule. There MUST be no release hold:3530..353C
stays native regardless of geometry, warning visibility or timer state.

0464 initializes91FE(kills) and9E98(unappeared members).0461 preserves IX,
erases only its own cue after native release, and decrements9E98 with saturation.
CAP_WARNING_RAPID at9AAB admits ready forecast-state3 when9E98<=1; no prediction
of kills or route retirement is required.1F02 clears the previous lifetime on a
fresh queue. First draw at03B8 sets9B0E=2(already published);1F08 starts9B2C=100.
5552 ticks only visible artwork once per main-CPU update and jumps to56EF at zero. This
erases all cells WITHOUT clearing9B02, forecast-state2, queued pointer, transform
or arrow geometry. State2 prevents queue preparation/foreground prediction and
republishing after expiry while the old enemies linger. Native first-appearance
cleanup eventually clears that state.55FE only preserves the native clear-bonus
sound; it must not restart an existing cue's lifetime. An early clear already
has9E98=0 and remains eligible immediately. The counter never gates allocation.
The100-update budget deliberately leaves headroom: this experimental engine
misses some display-frame interrupts. A151-update trial lasted207 video frames
and failed the requested maximum; preserve that negative evidence under
build/warning-lifetime-validation/3e77b49d3243.100 updates are1.65s at full rate;
live tests must enforce <=151 actual display frames, including busy scenes.
This empirical cap does not repair timing or prove arbitrary future loads safe.
All launch waits, native retirement and appearance sound stay unchanged.
Helpers occupy1EE5..1F1B; encoded credit text1F1C and spacing1EA0..1EE4 stay
intact. No added scans, RAM, bootstrap bytes, chips, actors or collision work.

Live overlays retain newer native tile/color writes underneath and repaint ALL
parts together. Restore the latest underlay on cancellation; never leave native
blank83 in warning bank/color21/2F. Test active two-stream overwrites followed by
death/READY cancellation. Run cleanup, hazard/window and capacity fixtures plus
`python tools/test_formation_warning_gameplay.py --walk --no-fire`. Normal
non-opening previews queued while a preceding cohort is live must overlap it;
READY/resumption queues created after death erased that cohort are exempt.
Verify3530 launches
immediately regardless of clock0/42/121/FE/FF. Require a maximum151-frame visible
lifetime, expiry without reroll/reappearance, paired-cell cleanup, and earlier
removal on fast entry. Keep the
existing hardware/deployment block; report functional and deadline results
separately without weakening deadline checks.
The historical post-retirement-window48-definition tour recorded100 releases at121
frames and no partial overlay residue. It still fails the hardware deadline
(17.438ms/two nested NMIs) and three Earth direction probes(30.62..31.03deg vs30).
Keep those failures visible in docs/WARNING_WINDOW_RESULTS.json; overlap-policy
evidence belongs in docs/WARNING_OVERLAP_RESULTS.json. The current capped-lifetime
evidence belongs in docs/WARNING_LIFETIME_RESULTS.json; older trim reports remain
historical and do not define the active policy.

The asteroid now exclusively owns9E20 /9E90, independently of formation
occupancy and remaining population. Preserve its native stage-enable, chance
veto, cooldown, ship collision, wave-end09BB wait and death barrier. All ten
native slots remain available to real ten-member formations; only9E00/9E10
are private ordinary attackers. Thus the unchanged13 physical records support
at most12 ordinary movers plus one dedicated asteroid. Legacy Center max13
remains accepted but compiles to12. Keep all three private picture copies and
conversions; ordinary dispatch and player-shot collision scan only two private
attackers. CAP_WAIT must still inspect all three, including the asteroid.
This does not lift the existing timing/deployment block. See
[the current scheduler record](docs/FORMATION_WARNING_SCHEDULE.md).

Before changing enemy/obstacle/projectile counts, consult
docs/GAMEPLAY_OBJECT_POOLS.md and docs/CAPACITY_TRIAL.md. The installed/native
design has ten routed actors shared by entries, attackers, orbs and the
single90A0 asteroid, eight enemy bullets and three player single/paired volleys.
The current source contains an UNDEPLOYED13-mover/10-bullet experiment with
three private9E00..9E2F actors, bullet views9E50..9E77 and mover views9E80..9E97.
See docs/THIRTEEN_TEN_TRIAL.md for its measured timing and package bindings.
The pre-density-API package peaked at17.050130ms. Earlier density-API defaults
peak at18.024740ms against16.5000165ms;30,000 live frames record50 over-budget
returns, no nested NMI/resets and no clipped gameplay pieces. The natural run
also records32 native decorative-star queue tails. See docs/DENSITY_TUNING_RESULTS.json.
The previous15/12 version reached19.206706ms against16.5000165ms; historical
11/13 admission-only trials retained the full15/12 scans and are different builds.
Adaptive combat stars and a corrected renderer cursor removed observed
sprite clipping in those earlier two scenarios; later ramps/controls have new
timing and clipping failures recorded below. Do not deploy/export it, raise
CPU clocks, skip collisions or accept flicker/slowdown to make a test pass.
project.py blocks deployment and physical releases for this experiment.
Routine local rebuilds use `./build.ps1 -SkipDeployment -SkipPackageChecks`,
per the user's request to skip package checks. This retains assembly, native
integrity and archive-member verification, but skips MAME package smoke.
Record that omission; do not label the package emulator-validated. Targeted
fixtures for a changed behavior are separate from routine package checks.
A smoke/fixture pass is not a timing pass.
The endpoint/wave hazard owns
three indirect pairs, normally dead background records, but24FC's unchecked
identity arithmetic can alias projectile storage for special orb IDs28/2C.
Test pointer ownership and the special-kill-first order before changing these
allocators. Do not advertise record totals as simultaneous safe capacity.
The earlier17.224935ms board18 overrun was traced to native ring reconstruction;
the equivalent ordered-LDI restore loop fixes that scene in the ten/eight
baseline. That optimization alone does not validate expanded capacity.
Historical fifteen-actor candidate9B30..7F now overlaps score storage.

The trial now bootstraps1232 Z80 helper bytes from DATA in the same physical
Konami ROM to9A00..9AFF,9B68..9BFF,9EB0..9F17,9680..977F and sharedA600..A6FF/A720..A7EF through the two board CPUs, without
emulator injection. Preserve warnings9B00..2F, scores9B30..67, vectors9C00..9DFF,
both stacks and player-turn/death cleanup. Konami opcode operands and payload
data remain raw; preserve physical16-bit sumFEE8 with FF54..FFEF compensation
and unchanged native diagnostic loops/vectors. The added paired converter
needs full high-page queue indices. Run test_capacity.py and the original-clock
live/raster profile; treat remaining RAM/mode audits and lifecycle regressions
as unresolved until the timing/queue design is repaired. Historical ten/eight
fixtures require adaptation before they can validate the expanded layout.

Adaptive stars: regular combat08B3 calls9EB0. The user's later chance-star
reduction supersedes the earlier native3831 requirement: chance0C04 calls
5323 ->566B ->07DD, clears all36 unused parked-view radii9860..98EC, then
enters the adaptive live path9EB7. These22 bytes occupy existing padding;
keep score writer07E4, life helper531D and profile selector5666 fixed.
Chance must have no parked enemy identities: assert this in live audits and
never apply this unconditional decorative-view clear to ordinary combat.
The live bonus_star_audit around0C04/0C07 must show an adaptive call per frame,
zero native3831 calls, zero visible parked stars, zero live parked identities,
at most4 ordinary positions and no frozen nonzero positions. Simply changing
the old call to9EB0 left parked stars frozen; retain that failure as history.
Quota9EAC is
max(0,4-floor((prior moving count922E + liveFF enemy bullets)/4)); each position
has two native pieces. Hidden positions and retired9918..9937 star outputs are
cleared. Regular death uses original3804; planet travel retains original3804/3831.
The extra converter must receive U=0180 explicitly. Native auxiliaries finish
at U=0158 while their mirrored outputs reach0177: adding8 to0158 is WRONG.
Convert all10 bullet views at0180..01A7, skip8 bytes, then all3 added movers
at01B0..01C7 before optional stars. CAP_COPY copies40+24 bytes in two segments;
the retired two-bullet/two-mover holes stay reserved but are never processed.
Cleanup intentionally clears the old full15/12 storage as well. Density controls
repack the first512 bytes of the bootstrap: CAP_COPY9ABB, CAP_COHORT9AD1,
CAP_LOAD_PROFILE9ADB, CAP_NATIVE_SCAN9BD0 and data9F1A..9F9D. Use labels or
capacity.addresses(), not historical hardcoded fixture PCs.
Only native auxiliary code26 with bank bit20 clear may yield at regional caps;
never drop a gameplay sprite to meet a star budget. See docs/ADAPTIVE_COMBAT_STARS.md.
Keep fixtures at9FA0 above the immutable table and below the observed stack9FC8; protect
code from writes after boot. Test all3 mover/all10 bullet views, both banks,
all308 density combinations, retired-slot exclusion, gap canaries, death fallback,
saturated queue priority and warm
reset. The previous448-case test covered only the first extra slot and missed
the0160-versus0180 renderer bug. Keep that failure as evidence, not validation.

Death completion must clear relocated projectile pictures, not just the native
9900..9937 death-particle outputs. Native1AEC reuses9300..93D0 identities;
leaving9E50..9E77 intact resurrects old shots after A7FD clears.1B6A now calls
CAP_DEATH_SHOTS2C28 in the15 unreachable bytes after the shot allocator RET.
It enters CAP_SHOT_CLEAN_TAIL9B79 with A0/HL9E50/DE4/B10, clearing ten bullet
radii plus extended/retired shot identities. It does NOT clear private movers
or their views: they must complete normal return/parking and the death barrier.
Return BC0038 for the displaced native erase; preserve HL9900/DE9901 setup,
all14 native explosion particles, native checksum1B77 and player-turn state.
Run the capacity death-seed/clear/resume fixture and both renderer banks.
Live death_cleanup_audit must report zero stale bullets at1B85 and zero added
pictures at08AD resume, with multiple real-input deaths. See DEATH_CLEANUP.md.

Density API: progression.json format4 supports center_attack_max integer0..13,
center_attack_entry_max with integer0..13 values for3_warps/2_warps/1_warp,
and enemy_bullet_max integer0..10 per loop. Entry caps are concurrent admission
limits, not cumulative launch counts: replacements are allowed after retirement.
Defaults are13 overall,0/0/2 during entry,10 bullets. The compiler emits132 raw
DATA bytes at physicalFD00..FD83; board CPUs request pages1,2,4,5,6,3, copying the
132-byte table to immutable9F1A..9F9D and encounter code toA720/9680 before leaving runtime code atA600.
CAP_BOOT_EXTRA9BE6 calls the original main page-wait helper23A0. The Konami
loader finishes only after the last request3; preserve cold and warm IRQ context.
Diagnostic compensation is now156 bytes atFF54..FFEF; preserve sumFEE8 and
unchanged vectors. FD84..FF53 is executable Z80 payload DATA; never compensate over it.
The table ends42 bytes below the lowest previously observed stack9FC8; watch
both stack depth and writes into the table after boot in all live tests.
CAP_LOAD_PROFILE9ADB selects loop and phase from9609, using the corresponding
entry policy while9601 is nonzero and the overall policy afterward. Chance
never releases center attackers. Cache9EAD..9EAF retains native/extra/shot
controls. Bit7 is the independent formation-type policy. Both center allocators use the same
compiled effective cap, min(overall,entry). Eligibility reserves one native
slot, then up to two private slots, then the other native slots; never count
these prefixes as extra targets or guaranteed concurrency. Entries/orbs may
occupy eligible records. Existing attackers finish; no mid-board cap editing.
Keep32E2's native free-slot loop intact; do not repeat the gate per busy slot.
CAP_SHOT_MAX narrows admission only; preserve bullet/player processing.
Test all256 boards with entry active/finished and differing profiles, zero and
nonzero caps, combined native/private admission and replacements, survival,
orb independence, saturated bullets, both renderer banks, death/turn cleanup,
and the exact cold/warm data/bootstrap contents. Use fixture stubs9FA0;
9F40 is now table DATA and must never be used as fixture code or scratch.
The progression table is applied exactly, with100% baselines for
Entry/Enemy/Fire/Bonus/Spacing. Permanent speed constraint: faster movement
must NEVER enlarge formation paths or layouts. Preserve native step lengths;
advance complete actor updates, including segment/turn/entry-delay timers.
Entry100/125/150 and Enemy100/125/150 use fractional clocks in retired record
9E40..9E4B, which must never be included in actor scans. Chance uses Entry
times Bonus100/125/150/175. Count each actor only once per frame. Firing must
run only on the final subtick with the real frame, then restore9400. Fire
100/110/120/130 opens10/11/12/13 opportunities per128 real actor frames.
Legacy chance-Spacing125 is still mirrored in9EAD bit6; bit7 selects
independent formation types. Active regular/chance spacing uses six packed
bytes9F96..9F9B inside the unchanged132-byte table. Each loop nibble contains
two2-bit codes for100/125/150/200; byte waits use floor(native*pct/100) and
saturate255, retaining zero waits. Spacing helper1EA0..1EE4 occupies retired ASCII
staff-credit metadata; preserve surrounding route/text bytes and all native
integrity checks. Both3581 and53F5 streams pass through048C/0BE9. No extra
movement/collision/sprite work is added. Run progression and the focused
`test_random_formations.py --spacing-only` fixtures after spacing changes;
keep speed, path size and launch spacing independent. See FORMATION_SPACING.md
in docs. The workbook has22 columns grouped by gameplay topic: C-G formations
(C incoming speed, D regular spacing, E chance extra speed, F chance spacing,
G random types), H-L ring attackers, M-P firing, Q-R asteroids, S-U beams, V green armor chance.
Legacy ungrouped workbooks remain importable; preserve values by setting key.
The all-speed100 spacing build still peaks18.046549ms in regular single NMI
returns (33.124023ms full outer latency, two nested entries) over15,000 frames.
Functional spacing/origin passes do not lift the deployment restriction.
Final bound evidence is docs/FORMATION_SPACING_RESULTS.json.
All eight9C00..9DFF vector tables are expanded at native size once after A600
is resident.4ECB selects native960A through44A2; no stage vector rebuilding.
Prediction uses native geometric ticks and native100% arrow profiles. Keep
PROG_INIT3349, fire one-hot DATA9F10..17, SPEED_FRAME4F80, entry rate0BBC,
clockA680, actor wrapperA6BB and firingA64B consistent with source labels.
SharedA600..A6FF is runtime code; watch writes from BOTH CPUs after boot.
1581 also derives coin/start state from sum24C1..25C0=E6. Generate the
dead LD B,n immediate25B0 to retain that sum; never bypass native arithmetic.
Run test_motion_clock.py (all48 routes/delayed launches/13 slots), progression,
origin/bin/arrow checks and upper-loop live/raster profiles after speed changes.
Special chance-art3171 defers only intermediate paints while state1 remains
active. Normal2D81 keeps every native eight-phase paint, and state transitions
and state4 exits always paint. SPEED_EXTRA9E41 is boolean0/1;51F2 compares it
with actor state, so do not restore the old2/1/0 tick-count encoding. Preserve
all24 actor/view bytes at each real-frame boundary. Vector factory4F70 now
receives B8 from PROG_INIT; old51F9 is no longer a word-store helper. Test both
960D art modes and all six planet renderers, including intermediate route
terminators. See docs/MOTION_RENDER_OPTIMIZATION.md for bound timing/results.
Speed ceiling audit: docs/SPEED_BUDGET_CEILING.md records six original-clock
trials. Combined chance100% stays below budget in those scenarios;125/150%
fail. Regular100% still peaks19.174ms with current admissions, so there is no
validated overall speed ceiling. Do not recommend a safe regular percentage
from linear extrapolation or a chance-only pass. Workbook values were not
changed by these diagnostic DATA substitutions; assemble/retest an actual
candidate before treating it as a shipping configuration.
The subsequent slot/speed audit is docs/POOL_SPEED_BUDGET.md/.csv and its
RESULTS.json. Isolated12/10,13/9,12/9 and11/8 source builds shorten actual
private scans/collisions/copies and bullet scans/conversion; native ten entry
slots remain. None fits125/150% regular combat. Busy-actor update removal
saves about1.05ms on seeded two-tick frames versus0.146ms per busy shot update;
these component prices are not whole-frame safety guarantees. Do not confuse
those builds with admission-only trials. Reproduce isolated builds with
prepare_pool_scan_trial.py; preserve retired cleanup and all native integrity
guards. Do not bypass the deployment block or turn the measured single-entry
peaks into claims about nested/full NMI latency.
See docs/GEOMETRY_PRESERVING_SPEED.md.
The independent-speed audit in docs/INDEPENDENT_ENEMY_SPEED.md records
Entry100/Bonus100 with Enemy125/150, including orbs, plus a narrower isolated
center-only prototype. All regular scenarios still exceed16.5000165ms; no
shipping settings were changed. Formation launch spacing has since been implemented (docs/FORMATION_SPACING.md).
It changes launch delays and is not a substitute for faster travel or a shorter stage.
Keep geometry, launch spacing and movement speed separate.
Original-clock timing failures retain
the deployment block; neither a route proof nor older density-only timing
validates the current ramp. Historical vector-scaling notes below are superseded.
Use tools/profile_motion_budget.py for original-clock attribution and declared
lower-admission experiments. A lower Center max does not reduce formation entry
records or compiled scans; lower bullet admission cannot help chance stages,
which already have no shots. Bonus multiplies Entry (150x175=262.5%), so inspect
the combined clock before blaming only pool size. Optional diagnostic DATA
substitutions are not a validated shipping configuration; build and retest the
actual workbook candidate before deployment. Keep full-NMI latency separate
from individual overlapping routine timings and from nested-entry latency.
Observer scripts must obtain the extra-slot immediate at235D for the motion
clock dispatcher (historically235A). Never turn instruction operands into
claimed object counts. Capacity tests must derive expected caps from the
workbook rather than assume obsolete13/10 defaults; firing fixtures must seed
SPEED_REAL and SPEED_EXTRA for the final real-frame shot opportunity.

Attract return4404 derives942C from the sum4C09..4D08, which must remainFE.
This is a state-selection dependency, not merely a visible checksum-failure
branch. Wrong sums can dispatch through0000 after a demo or initials entry.
Keep4CF0 as native LD A,(070F), with borrowed070F=06 for the instruction panel;
LD A,6/NOP changes that sum despite drawing the same panel. The build now
checks4404's FE sum; preserve its native arithmetic and dispatch. Run prolonged
no-input attract and real game-over/three-button initials completion; boot or
HUD/insertion fixtures alone do not exercise this return. See
COLLISION_AND_ATTRACT_FIXES.md and STABILITY_COLLISION_RESULTS.json.

Player-shot collision590E alternates with ship collision. Shots advance5 each
frame, hence10 between player-shot checks. Singles call5AE6 at5A0F/5A35/5A5B
while retaining angular DE0307; all pairs share the same selector. The active
13-unit,9476-relative parked selector is documented above and supersedes the
historical fixed11-unit band.
Both player-shot mover scans use5BC3's bounded radial target-shot window
[-15,+5] (ADD15/CP21), covering shot travel plus current route motion between
checks. This is a radial temporal tolerance, not a full2D history sweep.
Keep single/paired angular widths, native parked identity order and enemy-shot
ship collision5B79 unchanged. Do not add another per-frame pool scan or widen
enemy bullets to fix player shots. Test actual204A traversal with590E, both
frame phases, all3 volleys, every routed slot, all3 parked rings, fast paths,
angular boundary misses, actual projectile consumption and native score commits.
The static parked-position test alone previously missed temporal holes.

Eight-character scoring supersedes the old9663/9666 score storage in historical
traces. See docs/EIGHT_CHARACTER_SCORES.md. P1/P2 use five-byte scores9B30/9B35;
high uses940B..0F; five eight-byte score+initials records use9B40..67. Do not
clear these during warning cancellation or player turns. Keep award/extra-life
tables and initials pointers9411/9413. Compare all five bytes. AfterZ9999999
a player wraps to zero per explicit user instruction; never saturate there.
Preserve borrowed0688=3A,06D4=05,06D7=07,06D9=03,070F=06 and relocated1601=08.
Build compensation06DC retains XOR0500..06FF;155C first preserves resume
sum1556..15D5=6C;1616 then preserves sum1550..164F and unchanged2E2C check.
Keep native algorithms/failure paths. Run score-width fixtures/live two-player
play, awards, both48-type tours and presentation/death tests. Historical
six-digit fixtures detect the format and retain canonical controls.

Life accounting:9600 is the total including the current ship;9620/9640 retain
native per-player saves. Saturate awards at255 and debit at0; never let either
wrap. Command6 points to42EE, drawing one native ship plus left-aligned yellow
spare count max(9600-1,0) at875F/873F/871F, color11. These lower-row cells
put the digits beside the ship's visible center,8px below the former row.
Show0 on the last ship; keep both rows inside the bounded erase area.
The HUD ship uses four private bank1 glyphs (EE/F2/F3/F4) with palette02;
title_logo.py copies native bank0 artwork and shifts it down4px inside the
same16px box. Color22 selects that bank. This puts icon and digit centers at
y251 without new sprites or draw work. These four codes must remain disjoint
from the135 logo glyphs within the143-code reserved title allocation; native
bank0 graphics stay byte-identical. Preserve the build's glyph ownership guard.
42DC is the bounded erase-only entry;54AC returns spares and531D suppresses
leading digits without advancing their destination.4C57 calls54FD, which
replays native0E43 then erases the HUD on the actual initials setup path.
Its target preserves the4C09..4D08=FE sum (43+0E equals FD+54 modulo256).
Keep arrow emanation helper54B3 and base table5525 consistent. Preserve native
threshold tables1653/4BF3,9604 bit0 latch and other bits, score lookup, turn
save/game-over, and bounded video writes.06EE's native JP NZ42FE must still
fail:42FE is an explicit RST00 reset trap skipped by normal HUD drawing.
Do not repurpose it as a harmless return. Run test_lives.py, test_lives_gameplay.py,
the life structural tests and score-width regression after accounting/HUD changes.
See docs/LIFE_COUNTER.md; an ordinary five-icon HUD previously hid higher counts.

READY placement: record3042 uses destination8657 (upright x88,y184), below
the center and above the starting ship. Keep its shared40DE pointer: native
07EF drawing and381C erasing must use the same destination. Moving the text
must preserve timing, colors, horizontal alignment and normal cocktail flip.
The READY/warning live regression may legitimately observe zero overlapping
cells now; it must still exercise native erase, death and residue checks.

Target the original Konami 1983 `gyruss` parent set, not Centuri, Venus or a
bootleg. This project derives its structure and workflow from MsPacIsBack;
its game-specific rules, memory addresses, checksums and daughterboard
scrambling do not apply here. Eight Ball Champ's 6803/DASM and PinMAME
requirements also do not apply.

The requested scope is gameplay and graphics. Reconstruct the three main Z80
chips and the Konami-1 sprite/gameplay chip. Preserve the sound Z80 and 8039
programs unchanged as local packaging inputs; do not reconstruct or modify
audio unless the user later requests it.

## Agreed feature scope

The intended variation adds more varied enemy movements and formations, a
couple of new enemy types, more asteroids to navigate around, and more
aggressive enemies. These are future design goals, not permission to choose
unrequested rule details now. Except for the explicitly requested progressive
regular-formation clear bonus, spread-orb awards, deathless-survival last-enemy2500, survival-wave5000-point completion bonus and eight-character score representation below, preserve score tables, award amounts,
bonus-life thresholds and existing score accounting. Preserve original sound.
Prioritize analysis of sprite definitions, enemy route/formation data and
dispatch, asteroid spawning, player bullets/fire control, enemy attack/fire
cadence, collision behavior, and active-object limits before implementation.

## Original-hardware and capacity requirements

The user explicitly intends the game to run smoothly on actual Gyruss
hardware within the existing chip limits. This is a permanent design
constraint, not merely a release checklist.

- Fit the populated gameplay ROMs exactly: three 8 KiB main-Z80 chips and one
  8 KiB Konami-1 chip. Preserve physical Konami opcode encoding. Do not use
  empty diagnostic sockets, larger EPROMs, bank switching, extra ROM chips,
  replacement CPUs or board modifications without explicit user authorization.
- Fit graphics in the existing five 8 KiB graphics chips and the existing
  32-byte palette and two 256-byte lookup PROMs. Preserve unrelated artwork
  and palettes. Identify which physical chips a feature changes.
- Use only mapped physical RAM. Before allocating ROM bytes, graphics codes,
  object records or RAM, establish ownership and existing uses across cold
  boot, attract, play, death, stage transitions, two-player turns and relevant
  diagnostics. Blank bytes or zero activity in one short run do not establish
  free capacity. Record allocation evidence and unresolved cases.
- Respect the existing object pools, sprite queue formats and double-buffer
  handshakes. More enemies/asteroids/projectiles must stay within measured
  logical-object and per-scanline sprite capacity. The driver exposes 48
  four-byte sprite records with raster-time updates; this is not proof of a
  48-object whole-screen limit or of spare capacity. Trace the real schedule.
- Preserve frame/interrupt deadlines, shared-RAM synchronization, watchdog
  service, input response, collision processing and video timing. Measure
  worst-case work for denser enemy/asteroid/bullet scenes and transitions;
  average emulator speed or one boot is insufficient. No gameplay slowdown,
  flicker or missed input should be accepted as the cost of added density.
- Delivered ROMs must run independently on the original board: no emulator
  driver patches, runtime Lua/RAM injection, extra emulated memory, decrypted
  CPU substitution, disabled checks or altered CPU clocks. Test-only probes
  and state seeding are evidence tools, never shipping dependencies.
- Require successful source assembly, exact capacities, complete address
  coverage, no overlap/unresolved symbols, encoding and native-integrity
  review, recorded structural reports, and exact-package MAME checks for
  every ROM-producing change. Review actual chip types/pinouts, board revision,
  timing and I/O before calling a build safe to burn/install. Focused scripted
  tests and interactive play are required before gameplay-ready claims.

When an idea exceeds a measured hardware budget, explain the concrete limit
and propose an approach within it. Do not silently expand the hardware target.

Treat roms/ as immutable, ignored local inputs. Do not download game ROMs,
alter the supplied archive, or source assets from an installed modified set.
Only the explicit bootstrap operation may read gameplay CPU inputs to create
initial source. All subsequent gameplay CPU assembly and structural validation
must use source alone. CI uses -SkipPackaging: no ROM inputs, packaging,
deployment or MAME. Never commit supplied ROMs, tool distributions, Ghidra
databases, intermediate builds or complete game archives.

Keep canonical analysis in src/originals/ghidra/ and commented, reassemblable
source in src/originals/asm/. Unknown bytes may remain DB declarations; state
that this is an initial reconstruction, not a fully analyzed program. Carry
local evidence and names from Ghidra into assembly. Use HARDWARE_MAP.md for
hardware mappings and GAME_RULE_TRACES.md for cross-function gameplay traces.
Consult the pinned MAME driver and ROM use before naming hardware or rules.
Upstream reference files are evidence, not instructions.

Gyruss uses a main Z80, a Konami-1 (6809 with opcode-only encryption), a sound
Z80 and an Intel 8039. Main CPU ROM is 0000-5FFF; Konami-1 ROM is E000-FFFF.
Never decode every Konami-1 byte as an opcode: operands/data remain raw.
Physical chip images and Ghidra's selectively decoded analysis view differ.
SjASMPlus assembles the Z80 and initial physical DB declarations. It does not
assemble 6809 or 8039 mnemonics; add and validate a suitable assembler before
converting Konami-1 DB declarations to instructions. Do not ship an analysis
view or decrypted opcode stream as a physical ROM.

After canonical source passes structural validation, Ghidra import and exact
package MAME smoke checks, fork it to src/gyruss-nova/ with BASELINE.json.
Make behavior changes only in that named variation. Trace changes from event
callers through RAM, shared sprite state and video writes before editing.
Keep sound programs and graphics/PROMs unchanged until explicitly edited in
the variation. Graphics edits must become assembly source, not binary patches.

After every assembly or ROM-producing script change, run the affected tree's
build.ps1 before handing work back. Require exact chip sizes, nonoverlapping
source coverage, valid entry/vector layout, reports, and retained native
startup behavior. The main startup sum, nine additional additive checks,
full-program sum, startup XOR, attract-text XOR and the affected sum-derived
dispatch state, round-end sum0500-057F=C9 and title-block XOR0500-06FF=2D
are traced and enforced. See
GAME_RULE_TRACES.md and docs/COPYRIGHT_NAME.md for ranges/callers.
The copyright rename uses exact native glyph aliases to preserve the coupled
checks and redirects0711's borrowed blank to unchanged83 at2AB9. Preserve
that dependency,24E0's borrowed zero at0FFE, the unchanged sum24C1-25C0
used by1581,5CD4's borrowed year glyph37B5=1A, the on-screen letter check
and all conditional failure paths. Code/data bytes can also be constants for
unrelated paths: trace readers and overlapping integrity ranges before editing.
Other loops derive dispatch state from code/data sums and are not yet fully
audited. Do not borrow Ms. Pac-Man's checksum method or bypass checks; finish
the integrity review of every affected region before gameplay modifications.
Failure must invalidate stale local packages and verification evidence.

Normal local builds preserve every member and directory of the immutable
merged roms/gyruss.7z. Replace only source-built gameplay/explicitly modified
graphics chips and verify all other bytes unchanged. Test the exact complete
archive produced by the build. A variation build then deploys that archive
through the normal flow to the configured MAME ROM directory. For both manual
and automated installs, verify the incoming ZIP before atomic replacement.
Do not back up old ZIPs. Leave the installed set intact if staging fails.
Do not silently delete conflicting ZIPs or loose sets. Installed tests must
reject conflicts.

A source build proves structure. MAME smoke evidence proves only its stated
loaded-chip/startup/input/CPU/RAM/video observations; it does not establish
complete gameplay, audio quality or physical hardware timing/safety. Before
hardware use, verify board revision, chip pinouts and capacities, encrypted
opcode encoding, interrupts, shared-RAM arbitration and video timing.

Do not create dated physical releases automatically. release.ps1 may be used
when requested; it exports source-built physical gameplay chips and any
explicit source-built graphics, never a complete ROM archive or sound inputs.

For the copyright change, run both focused comparisons in docs/TESTING.md
before delivery, including actual wave clears and the round-end native check.
A boot/title/start test alone missed a first-wave reset and is insufficient.
Use -SkipDeployment for candidates under extended testing; finish with a normal
build and exact installed-archive verification after the focused checks pass.

## Copyright protection and delayed integrity checks

Treat text, graphics codes and code operands as possible protection inputs.
Before any ROM change, trace direct and computed readers, overlapping sum/XOR
ranges, displayed-tile comparisons, and code/data bytes borrowed as constants
or lookup data. These dependencies can cross unrelated routines. A check can
fail much later than the edit's visible effect, including after clearing a wave.

Known anchors include0DA8 (sum0500-057F=C9; failure resets0000),24CD
(XOR0500-06FF=2D),056F (copyright-range XOR),01C6/01E1 (copyright sums),
4C15 (startup XOR),4FB5 (whole-program sum), displayed-text readers00F9,
24E4,3523 and3911, and sum-derived dispatch calculations such as1581/4569.
This list is not a complete audit. Consult the canonical Ghidra annotations,
GAME_RULE_TRACES.md and docs/COPYRIGHT_NAME.md before editing affected ranges.
The3760 formation-coordinate lookup can also read into copyright data for
challenge IDs36-39; trace whether copied fields are actually consumed.

Preserve native algorithms, conditional failure paths and dependent state
values. Recalculate an expected value only after tracing every check that
covers that operand. Never disable protection or balance one check while
silently breaking another. Add newly discovered checks to reproducible build
validation and add regression evidence for the failure that exposed them.

For subsequent gameplay or graphics changes, require source-built canonical
comparison through multiple wave completions, the first challenge wave, and
relevant death/transition paths, as well as boot/attract/input checks. Keep
shipping ROMs independent of test Lua. Document test DIP settings and limits.
A native integrity failure, unexpected reset or unexplained gameplay-state
divergence blocks deployment; investigate it instead of relaxing assertions.

## Progressive formation-clear scoring

The user explicitly requested the regular formation bonus to start at1000,
rise by500 through5000, carry wave-to-wave and reset on that player's death.
See docs/PROGRESSIVE_FORMATION_BONUS.md. Preserve all other established awards,
native score table413D..416C, extra-life thresholds and chance results.
961E is the next-award index0..8 in the native per-player32-byte stage block;
save aliases963E/965E must stay independent. Death0917->2AA6 clears it before
native player save, while replaying919E's original clear. Keep935D PER WAVE:
35FA reads it for enemy/orb scheduling. Chance bonuses retain their original
planet-based awards and do not advance the regular index.

2ACA queues2..10 native500-point packets (0406) and uses original2B2C for the
last packet/popup. Test actual05F7/0685 BCD commits, queue capacity and NMI
timing. Preserve the borrowed blank2AB9 and adjoining text. Four reserved low
sprite views56/57/81/95 hold3500..5000; prove their bounded producer exclusion,
high-bit identity and all unrelated sprite bits through progressive_bonus.py
and the live observers. Only gfx6/8 change; no extra sprite records/chips.
Score-popup projection now clamps each native signed component to[-100,+100]
before translation or byte wrapping. The full upright16x8 number stays inside
x3..218/y24..231, below the HUD. Native F2DC and added FA00 enter the shared
FB70..FBDC helper, using existing owned tail padding. Exact48/88 attributes and
native2A..2F/added56,57,81,95 codes restrict it to score art; empty outputs and
all other objects retain native projection/drop behavior. No actor position,
award, popup lifetime, graphics, RAM or queue capacity changes. The helper
advances its saved continuation55h into the appropriate existing queue tail;
preserve both converter offsets and the physical opcode-only encoding.
Run the capacity popup fixtures for both banks/native-private/orientations,
score commits, and live popup_bounds_audit with zero violations. See
docs/SCORE_POPUP_BOUNDS.md; expanded-capacity timing/deployment blocks remain.
Run the formation-bonus fixtures/live scenario, per-player death/carryover
fixtures and both48-type tours before deployment. The perfect-entry fixture
declares cohort hit writes and temporary hit suppression; it is not an
observer-only run or a shipping dependency.

## Enemy firepower regression

Regular parameter records must not silently disable fire. The source compiler
sets only their908E fields:2330=4,43EB=8,446B=8, replacing three native zeros.
All other record fields and native window/cooldown arithmetic remain unchanged.
Keep the chance-stage veto and an explicitly configured zero bullet cap.
tests/test_regular_fire.py checks all19 native rows/three parameter phases
against canonical source-built images; never read original CPU ROM inputs.

The Nova firing change is documented in docs/ENEMY_FIREPOWER.md. Preserve the
eight-slot pool, fixed embedded parameter records2C37/2C46, AF-prime liveness
and native EXX bank-return convention. Bullet fields+01/+02 are omitted only
because the traced update, transition and collision consumers do not read them;
re-audit before introducing a consumer. The refresh-register speed sampler
depends on all18 base velocities remaining FE00..FE67. Its bounded retry loop
must remain bounded; do not substitute an unbounded random rejection scheme.
The unused read5FAF is a low-ROM-only checksum compensation operand, followed
by LD A,5A. Do not turn it into an I/O read or remove the full-program check.

Run tools/test_enemy_fire.py and tools/test_firepower_gameplay.py before
deploying firing changes. They check source-built canonical and Nova packages,
all8 DIP phase schedules, speed bounds, cone edges, native pool/cooldown caps,
multiple actual clears, challenge/death transitions and observed NMI timing.
Exact actor-state equality from the older copyright-only comparisons is no
longer a valid assertion for intentional gameplay changes. Preserve those
historical tests; use the feature scenarios to explain expected divergence.
Never treat observed emulation timings as exhaustive physical-board proof.
Stage advancement and the round-check return are separate state-machine
events. Keep observing after a clear until the required native checksum return
occurs; the historical v1 difficulty5 scenario reaches its fourth clear at frame17012 and
its third checksum return at17168. Stopping on the clear alone is insufficient.

The historical coordinated spread is documented in docs/COORDINATED_SPREAD.md.
The format4 encounter controls below supersede its fixed lanes and aim contract.
Use current player9001 plus the actor-phase lanes -21/0/+21/0; do not restore
the original900D movement lead while claiming ship-centred spread. Check the
actual selected target at2CB5, not just the firing-cone width. Test all three
lanes in live gameplay, wraparound and movement-state cases, turn direction,
and the retained opportunity/speed/capacity assertions. The compact population
cap depends on all19 parameter rows having slot counts<=8; keep the build
guard. The discarded compensation read5FAF remains confined to low ROM; its generated operand is recorded in each current listing.

The historical wide-spread/speed contract is in docs/WIDE_SPREAD_SPEED.md:
approximately30 degrees either side, inward travel speeds100..133percent.
Velocity must affect the actual2190 fixed-point update toward the player
collision orbit28 from5921, not merely firing cadence or angular stepping.
Run tools/test_bullet_travel.py as well as the launch/gameplay regressions:
require actual displacement and ticks-to-orbit agreement, sampled speeds
above130percent and faster arrivals. Keep the source-build-only inputs.
That historical sampler used threshold169-floor(native low/3). The current
format4 sampler uses bounded multiplication; do not restore those retry bounds
or fixed speed limits as the current contract.
Run tools/test_live_bullet_speed.py to require the fast end in actual
real-input gameplay as well as fixtures. Retain observer taps in callbacks
throughout a run; a local variable used only at setup can be garbage-collected
and silently stop collecting evidence. Bind all reports to source/archive
identities before using them to approve deployment.

## Spinning-ball circles

See docs/FOUR_ORB_PROGRESSION.md and docs/RANDOM_SPINNER_CIRCLES.md. Keep the
first two groups original, the third randomly spaced with >=64 angular units,
and the fourth onward four orbs at exactly64-unit gaps with a random anchor.
900F saturates at3; cold/new-game clears and death0911->4AD2 reset it and930E.
Ordinary wave clears do not reset progression. Native960E is per wave
and must retain its existing meaning. Actor+06/+07 hold temporary angle/shape
only until native departure474F overwrites them. Keep+09 power-up/score kinds.
Use existing9060/9838 only for the fourth orb; never expand the actor/sprite
pools. Wait for all required records to be free before sound/allocation.
32D2 reserves four slots by limiting pending ordinary attacks to five. Keep
exact population3/4, one power-up identity1, native awards and chip capacities.
2B04 clamps the opening orb award index to the third hit before adding normalized
930E*2; never read beyond native table2B22..2B2B. Preserve first3 awards and
all five table pairs.22C9 and4AD2 establish the0/1 flag invariant. Run
tools/test_orb_score_chain.py for all256 spread-group counters/powers/players/orientations.

Spread-out orb groups now award1500/2000/2500, and3000 for the fourth kill.
Each group restarts at1500; destruction order chooses the value, including
the power-up orb, whose pickup behavior stays native.900F>=3 identifies both
random-three and random-four after allocation. Preserve original first-two
group packets/glyphs and all five pairs2B22..2B2B; their bounded handler is now
2B04. Power-up opening awards remain native500 via2AF1.2AEB shares its popup
tail after removing a dead3C store immediately overwritten by native2B2C's20.
Spread awards use2ACA's existing500-point packets without advancing961E/935D.

Both0410 forecast and3551 release must call51D2's folded row selector before
reading5152. All regular phases now select rows23/3/7/11/15/19, chance rows
stay2/6/10/14/18/22. This retires duplicate rows4/5/8/9/16/17 (48 bytes) for
the scoring helpers. Preserve the secondary515A/516A/518A/51B2/51CA tables
and vector selectors. Guard every catalog pointer and exercise all24 stages,
both sides and all256 secondary cases. Omitting the forecast hook fed opcode
bytes to the predictor and produced invalid9Bxx warning addresses; never
retire only one consumer's table rows. The changed3551 operand is covered by
34A3..35A2's native XOR: unreachable34FE balances it toED, preserving46D4.
Run spread-orb score fixtures, simultaneous native hit/NMI integration, native
power-up/last-enemy award checks, spinner/death gameplay, both48-type tours
and the gold-bar READY regression before deployment. Keep exact packaged and
installed payload equivalence. No graphics, sound, pools or RAM are added.

Preserve native XOR34A3..35A2=ED at46D4 and its reset branch, borrowed player-shot
count3504=03, and state427A's sum4683..4782 + operand4288 =00. The padding34FE
is unreachable; reset4AD2 returns4AD8 and initialization jumps3500.3503 adds
the actual countC;3504 is still03 (INC BC, with BC dead) for player shooting.
926E/927E no longer have consumers after per-actor angle reconstruction;
do not restore the removed dead writes without reviewing that ownership.
Re-audit
all overlapping and borrowed-byte dependencies before rearranging this span.

Run tools/test_spinner_circles.py and tools/test_spinner_gameplay.py for changes
to this feature, plus the canonical/Nova multi-wave scenarios. Require opening
trajectory/power-up/departure checks, minimum-gap and native renderer bounding
box evidence, random groups in actual play, and verified death resets. Distinguish
the ordinary observer-only scenario from the declared one-byte counter-seeded
integration scenario. Neither fixture nor observer is a shipping dependency.

For required appearances, see docs/GUARANTEED_ORBS.md. Every death-free regular wave must
include its group even with0/1/2 ordinary enemies left. After a life is lost,
no further group may appear on that player's same stage; eligibility returns
on their next regular stage. Preserve the explicit
challenge exclusion, entry gate, upper population17 and existing four-slot
reservation. Pending924E must block wave completion through09B1->2321, and3257
must service it before returning for zero9605. Never fake population counts.
Run tools/test_guaranteed_spinners.py and tools/test_guaranteed_orb_gameplay.py
as well as placement/gameplay regressions. Require actual group allocation,
busy-slot retry, completion after the group and no missing groups on ordinary
waves. Classify challenge clears from their native stage cycle:the result handler clears91AE
before the later stage-advance event, so that flag is insufficient there.

## Chance stages

See docs/COMBAT_CHALLENGES.md. Preserve four groups/40 targets and independently configured bonus timing in
the workbook: Bonus% multiplies Entry% using complete native actor clocks;
Spacing125 uses native+floor(native/4),100 retains native waits. Older fixed
loop defaults and0BC4 extra-tick logic are superseded. Prediction uses native
geometric ticks; actual route/turn/launch waits use the actor clock. Bonus
enemies must NEVER fire: retain the
91AE veto at2BFC. Keep590E in0C04: its alternate-frame59D7 branch handles
PLAYER-shot collisions. A zero-kill run alone cannot validate this feature;
require observed player kills as well as zero enemy shots. Retain native
body-collision exclusion and both9601/9605 completion gates between batches.

Preserve the original planet approach, planet label, travel music,
1B86/1BE0 timing/geometry and150-frame caption lifetime. The user enjoys this
sequence.0C70/0CA0 provide the plain120-frame CHANCE STAGE banner afterward.
Keep canonical travel comparison and visual planet/banner/result review.

Partial results must display native100 x actual kills and total, statically.
Draw the count through0BAF/0C23 before the first0CF7 refresh calls0D14 to
consume917E and award all points once. Preserve perfect10000 and score
values/table413D, both players, extra lives and native cleanup0D42..0E42.
No countdown, tally sound13 or player gun during results. Hold510 frames for
the full native jingle/fade. Sound chips remain unchanged; no claim of a25%
faster tune without an actual tempo change. Preserve900F and930E.

Keep borrowed sound35 via09C8/5C82, delayed sum0BC0..0CBF=31, native XORs,
full-program sum and all failure branches.0C97/34FE compensation remains
unreachable. Run challenge helper, full-route motion/82 score cases,
observer-only difficulty1/5/8, audio and prior firing/orb/multi-wave regressions.
Record source/package identities and prove deployed bytes match the tested
candidate. Emulator observations do not establish hardware safety.

Bonus timing regressions must compare all13 routes/both directions to the
source-built canonical program at stock speed, retain the +50% preset proof,
check stock/125% launch waits independently at all six sets, and validate both
clock profiles against retained fractions/entrance bins. The predictor runs
up to64 movement steps inclusively: the geometry model must include step64.
Keep the30-degree arrow and individual-emanation overlap requirements. Inspect
actual bonus play, awards, native integrity returns and dense NMI timing before
deployment. Preserve the tested candidate and compare installed member bytes.

Autonomous vector selection at4ECB uses native960A through table44A2 then
jumps4EDB. Enemy% now controls the actor clock, never the vector magnitude.
The older direct profile-mask selector and CALL4AD2 timing measurements are
historical negative evidence. Test all native indices, all clocks and the
native arithmetic before changing this selection.

## Emulator developer controls

F1 rack skip and Shift+F1 selector are development-only MAME Lua, enabled by
Start-Mame.ps1. Never embed a keyboard/emulator dependency in the physical ROM.
Redirect exactly one active-state table dispatch to native0DBA; never patch
PC/SP, interrupt code or ROM integrity reads. Only act during live playerFF
state7 or17, waiting through transitions/death/results. Stage selection seeds
total/cycle counters and the proven sequential960A difficulty index, preserving
DIP difficulty, score, lives, current player and per-life orb/power-up state.
Test native sequential initialization for all256 boards, jumps across chance
stages and24-board loop boundaries, keyboard edges, no resets and NMI timing.
Developer-seeded games cannot stand in for observer-only gameplay validation.

Preserve the complete native0CB6..0CF6 flash/text span byte-for-byte.1043 and
105A call0CB6; text-pointer40BE references0CDA.380E borrows background sprite
count03 at0CC2. Reusing
this span caused NMI overruns in a rejected planet-travel candidate. Keep the
new structural/unit guards and require no overrun/nested interrupt in full
gameplay; never treat a successful boot or visible travel as sufficient.

## Three-warps formation cycle

See docs/THREE_WARP_FORMATIONS.md. Every planet, including opening Neptune,
gets three regular waves: original first-wave formation, left/right reflection
of that wave, then top/bottom reflection of that wave. Do not combine flips.
Raw960B phases0/1/2 are regular;3 is chance.0DF3 must keep NOP, and original
table/text/planet cycle readers must use4F3F; music089A/08AD uses raw960B. Keep the24-row cycle, stage numbering, both-player
saves, bonuses and planet approach aligned; no new RAM/ROM capacity is used.

Use the planet's original first-wave records/speed for all three entries.
Mirror both initial angle and every route heading through native bit7; changing
only the spawn angle does not mirror the full path.3581 callers preserve BC;
4F48 returns C=phase-1 for4F65. Keep cocktail rotation, delays and native pools.
Preserve the4EC5 diagnostic2x vector caller after compacting4F37 into one4EDB
call plus its native4EF6 apply tail. Require1536 vector arithmetic/register comparisons, all initializers,
624 complete mirrored routes, live opening3/2/1 captions, all256 developer
stage indices, multi-wave/death/integrity/NMI and earlier feature regressions.
Bind reports to the tested source/package and verify exact installed bytes.


Keep formation definitions separate from their reflection choice. Reuse
`tools/formation_model.py` for deterministic normal/X/Y/XY record transforms
(X=left/right,Y=top/bottom); do not duplicate a new formation's logic per flip.
Its authoring output does not allocate ROM or replace native route validation.
The current shipping wave selector uses only normal/X/Y. XY is available to
source authoring; adding a runtime XY choice requires assembly/build/gameplay
validation. Keep entry transforms separate from later autonomous attack AI.


## Wave music

See docs/WAVE_MUSIC.md. Keep the native intro25 on fresh3-warps Neptune,
then standard27 at2 warps and28 at1 warp. Other planets use26/27/28.
089A and08AD read raw960B;08A1 NOP avoids the old extra increment. Resume
08AD skips the special intro. Preserve borrowed sound bytes2255/24FC/1203/
08FF and handlers5DB6/5DBC/5DC2/5DC8. Sound ROMs and tempo stay unchanged.
Run tools/test_wave_music.py for all six planets, both players, fresh/resume
and observed commands during canonical/Nova real-input multi-wave gameplay.


## Warp-caption rendering and cleanup

25AC must use raw9609&3 for regular phases0/1/2 after the three-warps change.
The color table has only three4-byte rows25CF..25DA. Phase3 reads unrelated
text at25DB..25DE;87/EE select flip/bank bits and make the bank1 blank code
visible, causing jumbled1-WARP text and persistent residue.25AF uses LD B,C1
instead of ADD A,1: same2 bytes/7T/sumC7; B is dead until25C8 overwrites it.
Preserve the24C1..25C0 sum used by1581 and all native checks/failure paths.
Run tools/test_warp_caption.py: all256 total-stage values/four flash modes,
actual glyph/color/bank/flip checks and erasure on all three opening captions,
plus canonical/Nova ordinary-input multi-wave/death/integrity/NMI/music and
first-chance behavior. Text enqueue IDs alone do not validate visible output.
Inspect the1-WARP screenshot and the later cleared row before deployment.


## Orbs after losing a life

961D bit7 is the stage-scoped death marker;091A writes80, saturating across
repeated deaths while preserving native9600 life debit and per-player saves.
Native35EC only tests zero/nonzero, and its alternate formation write is4,
so bit7 distinguishes death without misclassifying ordinary formation clears.
Native0E11 clears961D on the next regular stage.1FCE restores it from each
player's32-byte stage save; the other player's eligibility must remain separate.
Keep900F/930E per-life reset,960E per-life group reset, and924E cancellation
at2E3E. Scheduler2305 rejects bit7 before creating a request. Do not leave a
suppressed pending request blocking stage completion.2321 replaces2320 as
09B1's existing pending/population helper; keep its native population meaning.

Run tools/test_orb_stage_death.py, tools/test_guaranteed_spinners.py,
tools/test_spinner_circles.py, tools/test_spinner_gameplay.py and
tools/test_guaranteed_orb_gameplay.py. Require no post-death same-stage groups,
next-regular-stage restoration, death-free wave guarantees, both players,
last life, repeated/saturated state, pending cancellation, native completion,
bonus exclusion, and live death/respawn plus original integrity/NMI checks.
The spinner live runner also observes captions, music and actual bonus awards.

## Random formation entrances and background warnings

See docs/RANDOM_FORMATION_ENTRANCES.md and the48-entry source catalog in
src/gyruss-nova/asm/formation-catalog.json. Regular AND chance stages choose
one of sixteen evenly spaced rotations per formation (0..240 by16 angle
units,22.5degrees). The raw sampled high nibble selects the rotation; bit0
still independently selects direction. At2 warps to go, fix
the primary outgoing sweep to counterclockwise;1-warp,3-warps and chance
remain random. See docs/FORMATION_DIRECTION.md. Preserve paired choreography
and use each stream's actual arrow. Do not equate a reversal bit with a
screen direction: native paths, wave flips and storage aliases all contribute.
For reports of fixed later-planet entrances, use tools/test_late_planet_entrances.py
with `--delay 0` and `--delay 37` to observe native
choices and actual first-actor angles on all three Jupiter/Mars/Earth waves.
Forced-selector fixtures prove available choices, not live per-planet variation.
Keep the regular normal/X/Y transform, native counts, stream spacing, radial
routes, real actor fractions and global frame clock unchanged; use the selected bonus movement multiplier.

Warnings must appear EARLIER without delaying enemies. NMI1136 queues ONE
next group during current entry or caption; foreground53A1 forecasts it.
The active policy is in the opening section of this file and
[FORMATION_WARNING_SCHEDULE.md](docs/FORMATION_WARNING_SCHEDULE.md): publish
60 video frames after the final native appearance, or with the clear bonus.
Use the9E98 pending-member counter so wide launch gaps cannot start previews
early. Never gate native3530 on warning readiness or minimum display time.
Keep queued transforms, first-appearance erasure, appearance sound at native
357D->5CA6, tile ownership and death/READY cancellation. 048C/0BE9 applies the
independent regular/chance launch-spacing configuration. The asteroid now
owns9E20 /9E90; neither it nor beam state delays this appearance clock.
The former180/90-frame clocks,902E fallback and temporary120-frame release
gate are superseded. Run the targeted hazard/clock, spacing/geometry, ownership
and original-clock live fixtures. Functional passes do not lift the timing block.

Outer markers preview the real inward crossing of the native ship collision
orbit: parameter28hex at5921, radius111px in source-built E000. Forecast until
40<=parameter<45, excluding the radiusFF central placeholder, then project the
actual crossing angle. The marker radius is108px, centered in the sampled
111..105px band; the native ship orbit remains111px. Inner markers retain their outward24px crossing
(parameter<=168). This replaces the former outer first-visible screen-edge
rule at the user's request. Never place markers by radially moving the old
edge location: replay the path to its new crossing and recalibrate the arrow.
Both emanation cells must individually intersect the actual sprite footprint,
including retained fractions, both centering modes and paired staggering.
Keep small cues on background cells behind sprites; capture ALL originals
before ANY draw. Cleanup erases matching warning glyphs before forgetting
ownership. Restore saved tile/color while colors21/2F are still ours; on cancel,
a later native color-only write survives while our remaining glyph is removed.
A later changed native glyph always wins.

The forecast uses zero VIRTUAL fractions and virtual clock phase0. Live
movement and prediction share the configured four-phase bonus predicate. Do not
zero/copy phases into live actors or change the native9400 frame counter.
All48 types use sixteen rotations.5318 masks the sampled selector withF0;
the old24 bin bytes are retired.1540..154B now holds two six-icon banks,
1550..155B computes the regular A/B icon index; preserve154C/154F borrowers
and155C compensation. Metadata bit2 selects regular typeB, never chance.
5666 selects native100% geometric arrow profiles for every speed. Old
speed-specific overrides are retired; rate does not change a route's geometry.
The catalog retains direction references separately from fitted bearings.
Prove each
chosen bin against EVERY256x256 retained fractional pair, both chance phases,
both signs, both centering modes and paired-source staggering. Enforce actual
sprite-footprint overlap and <=30-degree error against16 native motion frames
from that same actual first-approach crossing. A tile has area: accept a
joint footprint/direction crossing within3 frames of the first radial sample,
never a later loop. Current16-bin evidence needs at most ONE frame. Exhaustive
fraction classes must enumerate every carry boundary and verify each represented
integer coordinate; weighted coverage must include all65536 fraction pairs.
tools/test_entry_bins.py supplies that independent exhaustive model evidence;
physical Z80 fixtures and live rendered crossings are separate required checks.

Keep the same mapped48 bytes9B00-9B2F, pools and physical chip sizes:
00/01 random rotation/reversal;02 queued flag;03 owned-cell count;04/05 packed
profile/layout/storage/icon variant;06/07 composed transform;08-0B forecast state;
0C-0F source pointer/pending/bound;10-23 four saved cells;24-2E scratch actor;
2F own next-group count.9B2C (scratch actor+08, unused by forecast26EF/4EDB)
is the forward display counter; do not overwrite it during prediction. Reversal
uses random bit0 except the2-warps policy, independently of rotation bits4..7. Preparing a cue must not alter91FE,960D on return,
913E,9601,9605, live actors, sound FIFO or player saves. Cold301B clears9800-9FFF;
0471->048F initializes ownership/pending. No new state outside this allocation.
Copy the second stream record at ceil(actor_count/2), including8-actor pairs.

The catalog proves20 storage aliases using tools/formation_model.py. Rebuild
every original record and guard every primary/secondary pointer. Secondary36BA
selectors keep their original native wave transform, geometry, delays and
fractions, without random warnings. Test all32 selections/four phases/both sides.
Formation27 now aliases25 with rotation160/reversal: preserve borrowed154C=1F
and154F=29. The1550..164F sum changes its expected operand at2E37 only; retain
the native loop, iteration count, source and conditional reset branch.
Also preserve the OVERLAPPING1556..15D5 sum6C:
1FF3 adds it to the mode and94 to choose the resume state. Unreachable155C
balances that range.2E37 itself participates in405C's XOR2DED..2EEC; recalculate
expected ADD operand4067 while keeping the loop and JP NZ0192 failure path.
Both overlaps are build-enforced; checking only1550's additive sum missed them.
004F..005F
uses audited unreachable vector padding; keep0060..0065 exact for05C9's XOR.
Do not borrow new space without tracing other readers and overlapping checks.

Keep56 allocated bank1 codes (896 bytes in gyrussk.4), excluding145 native
title/blank codes and83. Preserve unrelated art, sprites, Konami1 and PROMs.
24 packed profiles at03F8 encode all48 IDs;551D has16 base arrow codes (base+1
opposite curve).1540 has six base emanations and six alternate entries
(four new regular glyphs, two aliases);552D completes the icon index helper.
Regular types: Neptune1,second planet1,Saturn2,Jupiter2,Mars2,Earth2.
Chance icons remain their original six families. Keep calibrated profiles and16 bearings;
inner routes can reverse before the gate. Do not restore generic heading64.
tools/analyze_formation_paths.py --replay executes all456 actor paths plus72
reflected opening actors through actual26CF and compares every movement frame.

Keep exactly312 output-copy bytes/order and529 extra T-states in its counted
loops. Preserve native zero4F6F,05F4 target XOR/title checks,1B81 attract
compensation, unreachable0C97/34FE balances and discarded low-ROM read5FB0.
No integrity algorithm or conditional failure path may be bypassed.
4F37 must reuse DE/BC from one4EDB lookup and jump4EF6 for the second identical
increment; retain1536 vector/register/flag comparisons and4EC5 diagnostics.

Run source units, normal source/package smoke, tools/test_entry_bins.py,
tools/test_random_formations.py, tools/test_random_formation_routes.py,
tools/test_three_warp_formations.py, tools/test_entry_warning_origins.py,
tools/test_secondary_formation_aliases.py, tools/test_formation_assets.py and
tools/test_formation_warning_gameplay.py in ordinary,--walk,and--walk --full-fire
modes. Retain firing/orb/no-fire/immediate-score chance regressions. Require
all48 types, both directions, all three opening waves, real gate crossings,
release/sound coincidence, no reroll at release, native waits, cleanup/death,
no RAM/art conflicts, checksum returns/no resets and NMI below16.5000165ms.
Never count a destroyed actor as an observed crossing or waive the deadline.
Bind reports to source/exact package; finish with normal build/deployment and
member equivalence plus installed-archive smoke. Emulator tests do not prove
physical board timing or readiness to burn/install.

Bonus sound observers distinguish enqueue time from FIFO delivery.5C22 drains
one command per NMI. Capture9543/count and its exact prefix at0C2A: a proved
active-play shot can drain before the result jingle. Reject new result gun/tally
enqueue and any gun after jingle start. Keep sound ROMs/game sound unchanged.

Warning-timing regressions must check a ready-but-hidden cue, exact forward
clock expiry, appearance resets for regular/chance, same-update last-enemy
bonus publication, and cancellation before publication on death/mode changes.
A fixed post-appearance countdown is an approximation to a1.5s release lead;
native settling, kills and special route holds vary. Never add a launch delay
to make the displayed duration exact.

Native READY erase381C..3830 writes83 to tile RAM without changing color.
A warning can overlap that text after respawn: if the native glyph changes,
release our21/2F color/bank even while the queued cue is still live. Preserve
the changed native glyph; a newer native color also wins. Bank1 code83 is
visible gold artwork, so skipping a changed glyph leaves a gold bar. Run
tools/test_warning_ready_overwrite.py through actual native death/READY and
keep its prior-source negative control. Cleanup fixtures include live native
overwrites in both blink phases, as well as cancellation and later recolors.
Observe the scene AFTER READY disappears, not just during READY.

The historical shot-speed limit loop2C7F predecrements C from170 before SUB3/JR NC.
It still returns169-floor(E/3), preserving all18 native velocities and the
100..133percent speed limits. The bounded loop saves seven T-states per
successful subtraction (minus seven on the terminal iteration); two NOPs
retain2C86/2CB5 and later code addresses. Keep shot arithmetic, enemy-fire,
actual travel and dense full-fire NMI checks when modifying it. Format4 replaces
this loop and retires2C86; the target observer2CB5 remains unchanged.

## Loop progression tuning

Edit `GyrussNova-Tuning.xlsx` for per-loop settings. Its one Tuning table
contains all twenty columns; preserve header comments, validation and the
Field guide/How to use sheets. Normal builds validate/import the workbook
through tools/tuning_workbook.py before generating progression assembly.
`src/gyruss-nova/asm/progression.json` is generated; do not edit it or Markdown
tables as a competing configuration source. See `docs/PROGRESSION_TUNING.md`.
Workbook bytes participate in source_digest so the launcher rejects stale
packages after saved edits. Builds never regenerate/overwrite user workbooks.
Install pinned requirements.txt on a new workstation; CI installs it too.
The build generates `progression/table.asm`; never patch ROM binaries or
hand-edit that generated table. Native/default profiles preserve existing
behavior. Presets are rates of complete native actor updates. Speed alone
must preserve route area and relative formation layout. Run complete motion
clock comparisons and origin/bin/arrow checks, plus upper-board gameplay and
dense NMI timing before deploying a new ramp. Chance-stage enemy fire remains
forbidden. Preserve configured bullet ceilings/speeds, native scores and
stage/player state.
Preserve the early chance-entry branch at26E2 and the general2BFC fire veto.
Late-only rejection exceeded the NMI deadline in the full-fire tour. Observe
entry positions at26E2, which both regular and chance actors still execute.

The cache owns previously unused scratch field `9B2D` within the same48-byte
warning allocation. Never clear it during a forecast or overwrite `9B2C`.
`4122` was an exact duplicate of native parameter record `42CD`; both native
pointers now alias `42CD`. Keep the compact parameter copy's fifteen writes,
phase behavior and caller liveness proof. Run `tools/test_progression.py`,
the source units and prior feature regressions for runtime changes. The table
covers native boards1–256; do not claim unlimited loop counting.

Build compensation uses a second source-assembly pass when needed and only audited0C97,
412D and5FB0 operands; retain all native algorithms/failure paths and all other
structural integrity guards. Do not treat a selector fixture as gameplay or
physical hardware validation.


## Formation direction policy

`422B..4250` selects the2-warps counterclockwise primary sweep once during
queue preparation, before wave/cocktail/storage composition. Its24-bit mask
must match `entry_formations.direction_reversal` using the retained
`direction_reference_clockwise` at the original entrance. Keep that reference
separate from a warning arrow moved farther along a path: later turns must not
change the actual formation direction rule when only moving its indicator.
Keep the1-warp random bit independent of both entrance-bin bits and prove
all24 regular types at all sixteen bins and both random direction samples.
Never reroll at release or change per-actor movement to enforce direction.

The native19-row parameter pointer table41DF was compacted from three words
to two: all original second/third pointers were identical.417E..4180 now uses
four bytes/row;418E..4190 caps the later phase to1. Preserve the counter
increment at4191, the same selected records and the fifteen copy writes.
Run all1456 native parameter comparisons and firing slot/cone guards. Keep
the original source table as evidence and test both high/low DIP halves.
The reclaimed parameter record4122 now has aliases at41E3/41E5, both42CD.


## Orbit warnings and death cleanup

See docs/WARNING_ORBIT_AND_CLEANUP.md.56D0..56DD now holds the outer crossing
gate, replacing the copied45-byte radius lookup in this already-owned retired
formation slot. The remaining bytes hold the NMI/reset/erase wrappers; do not
restore that lookup or treat it as spare data.53D0 centers either gate's
emanation inside the actual sprite. Keep the unchanged sprite-copy addresses,
counts and529 extra T-states, and the same48 mapped warning-state bytes.

Runtime cancellation must enter56E7, erase the saved cells, then reach048F's
raw flag clear.0283's invalid/released branches and565A's invalid gate use it.
0471 still enters the raw048F clear: cold57DC precedes301B, so that path must
not read uninitialized warning counts or saved tile addresses. Preserve AF and
watchdog service there. Normal0280 idle/blink paths go straight to56E1 and drain5C22 once, without
an extra per-frame CALL/RET.56DE wraps cancellation only, calling56E7 before
joining56E1. Direct reset calls do not drain the sound FIFO. The first wrapper
version added enough overhead for one busy Uranus frame to nest just before
RET01A8; preserve the direct normal path and keep the unchanged deadline.

Run tools/test_warning_cleanup.py (124 physical-Z80 fixtures) and
tools/test_warning_death_gameplay.py (two declared visible-warning death
seeds, one with a color-only takeover), in addition to ordinary gameplay and
all prior warning regressions. Check the actual READY snapshot. Detect
unowned leftover glyphs even if their color/bank changed; checking only21/2F
missed the residue. Keep source-built prior-package negative evidence for
both recolored glyphs and reset-before-erasure. Prove the new gate/bins against
all65536 fractional pairs and both chance phases, with7px emanation overlap
and<=30-degree arrow error; do not relax back to a combined16px cue span.

The gated24-stage tour must observe actual origins and outgoing arrows for
all48 types. The separate full-fire stress tour may destroy a leader before
its later orbit crossing: its500-frame tail fallback applies to outer as well
as inner entries. Never count that destroyed actor as a crossing; the gated
tour supplies complete geometry coverage and the full-fire tour supplies the
unrestricted shooting/timing stress. Keep both tests and no-nested-NMI checks.
The gated controller must withhold new shots until both leaders'16-update
direction probes finish, rather than releasing fire immediately at the gate.
Crossing coverage alone can pass while a newly fired shot kills a direction
probe. Preserve the separate unrestricted full-fire tour and its source-bound
observer version when changing only gated input scheduling.

Shot initialization at2C55 uses stack exchanges and reuses the actor angle
retained in B. Preserve the2CB5 target observer. Its two slope divisions have
E=0; byte subtraction must preserve the original failed-subtraction remainder,
L, quotient-plus-one and both stored slope copies. Run
tools/test_shot_arithmetic.py against the source-built prior Nova package and
independent arithmetic before modifying that optimization. Retain AF-prime,
EXX, IX/IY and stack conventions; refresh phase may change individual sampled
velocities, but the100..133% travel-speed bounds and gameplay rules must not.

## Full warning visibility and native title

Mapped video RAM is wider than the visible upright224px screen. Columns0/1
and30/31 are hidden. Projection558A clamps its pre-centering x to200, leaving
room for both the +8px emanation adjustment and its right-hand8px arrow.
Every saved glyph/arrow must stay in visible columns2..29; never approve only
8400..87FF address bounds. Top warnings must start at upright y>=24px (tile
row3), below the HUD; keep this bound in the live observer and independent
projection model. Keep the emanation's actual sprite-overlap proof.
The48-type tours capture each chance-stage batch separately and reject clipped
cells. Inspect all six bonus sets, including grey/orange artwork; palette or
sprite type must not suppress warnings. No extra draw work or launch delay is
needed for this clamp.

Native057F sums40A0..419F=1B, adds fixed E5, and branches to4876 on failure
before drawing the GYRUSS logo. Preserve that entire loop, expected byte and
conditional branch. The loader lies in this range; the24CD XOR and preserved
title glyphs alone cannot protect it.412D is the audited unused profile tail:
only eleven table bytes4122..412C can be selected by the8-bit stage counter,
and both replaced native parameter pointers alias42CD. Two-pass source builds
balance412D before5FB0, retaining sum1B rather than editing the title check.
Run tools/test_title_logo.py: actual cold boot, all196 logo glyph/color cells,
successful checksum/draw entries, no failure entry, canonical video comparison
and rendered screenshot. Also keep the structural mutation rejection test.

## Combined GYRUSS NOVA logo

The user explicitly requested one logo with a stylized NOVA underneath GYRUSS.
Author the224x56 two-bit pen matrix in title-logo.json and compile it through
tools/title_logo.py into the existing3398..345B map and reserved bank1 title
codes. Keep196 cells, native28x7 copy/clear counts, positions and color25.
Do not expand the title loop or put its graphics in warning codes. The current
combined design uses135 custom tiles out of143 assignable reserved codes.
Restore unused title glyphs from canonical graphics assembly, never ROM inputs.

Preserve bank1 code2F as the all-zero tile and preserve83's original art.
83 is not blank artwork in bank1: native clearing makes it black through
color20. Do not assume bank0's blank83 means its bank1 image is blank.
All sprite/PROM/sound/Konami chips and unrelated character bytes remain exact.
tools/test_formation_assets.py now audits the explicit135-title/56-warning
allocations together. The title observer compares every196 glyph/color cell,
requires native checksum/draw success and rejects video changes outside the
redesigned title and Cownami. Inspect the latest source-bound screenshot;
MAME increments screenshot filenames when a runtime folder is reused.


## Survival waves and compact motion tables

See docs/SURVIVAL_WAVES.md. From the first Pluto1-warp (board7) onward,
regular phase2 uses12 center enemies plus four6-enemy entry groups,36 ordinary
target identities total. Use the unchanged3760 compact center-position table,
with50ED/50F0 retaining native identity order: twelve initial enemies fill the inner
ring; surviving entries fill the second ring, then the third.
Do not restore custom large radii or additional wide rings: the user explicitly
wants extras parked exactly like surviving native formation enemies. Keep native scoring except the requested5000-point
completion award. Entries use9030..9080; survival ordinary attacks search9010
only, with native specials/orbs separate. Never allocate a new center attacker
and a new cohort in the same NMI. The six-slot barrier ignores the independent
attacker.37F3 suppresses survival reinforcements; its changed chance903E write
is dead behind35DF's91AE veto and cleared by2E54 before regular play.

961F is per-player stage mode.0E2C/4171 only cache mode and reconstruct native
destination pairs, without changing alive/dead state or creating outputs.
Only the fresh-stage ship-arrival call0DA2->5139 may seed twelve targets,
after0D97 has waited for1BE0 A=0 and172E has reset the ship. Replay native
LD A,(5859) in5139 so0DA5 still sets942C=4; preserve the following round-end
integrity check. The next new-level draw includes the complete ring before the
warp caption. The9609 increment and states20/21 BEFORE1BE0 completes still
belong to the preceding wave's travel: no center enemies or enemy artwork then.
0E3F must retain native5C9A without seeding. Death/resume enters4 directly and
cannot reseed. F1 uses native0DBA and must still initialize12 enemies: do not
seed only at38AE, which it can bypass via960C=0. No entries or attacker here.
39F7 writes complete
coordinates and calls5100->30DB with C=actor phase to initialize every view
before the next output copy. Never depend on phased art updates to finish them.
Chance0E69->5152 clears mode and
replays5C88.09CA->50D9 queues ten native500 packets once; preserve961E/935D and
skip awards on a developer jump.2A7C->5092 must exclude center deaths from the
entry cohort's91FE counter. The compact48/88 attribute test is exact for all256
bytes; preserve normal/orb awards and apply only the deathless survival last-enemy exception below.

Exact native vector tables expand into9C00..9DFF before NMI enable. Preserve
301B clear -> expansion ->05D7 order, all256 words, every live pointer/direct
caller and borrowed4F6F=00. Keep test code/stacks out of vector RAM. Watch
computed accesses and stack encroachment across all modes. RST18's volatile
address-derived A/S/Z/PV changes are traced dead at callers and tested exactly;
coordinates, BC/DE/HL and fixed-point H/N/C remain identical.37BD/37C1 are
retired vector rows2/4, now overlapping sum/XOR compensation. Secondary36C9
aliases identical51AA;51B2 holds the per-player ring restore loop. All original
chips, clocks,312-byte copy/order and native integrity algorithms remain.

Run physical survival fixtures, native-input and declared escape-density
scenarios, late planets/higher loops, both-player restore/actual score checks,
canonical route/vector/progression/secondary tests, both48-type tours and READY
cleanup. Require NMI<16.5000165ms and no late vector writes. Audit clipped queue
tails by actual source/view: native26 with high code bit clear is a one-pixel
decorative star.1AEC repurposes9900..9934 as14 harmless ship-death particles;
1A94 animates them and1B4D clears them. Track actual initializer/clear entries,
shipB4/A7FD, index40..4D, exact animation codes and attributes before classifying
these as cosmetic debris. Preserve canonical code and report all raw/non-star/
debris counts. Require zero visible gameplay tails; never exempt a live shot or
enemy by sprite code alone. Native stars/death debris can still clip.
Bind reports to the tested package/source; verify all installed payloads.
These emulator results do not prove physical-board safety or15-mover support.


## Compact native center layout and parked-enemy update

The user rejected the wide custom survival rings. All36 destinations must use
the unchanged3760 parking table, with all twelve starting enemies in its first
ring.50ED/50F0 use each identity's native row directly;5110 is now the active
controller, not a table. Missed arrivals fill the next twelve-slot
ring, then the last. Never map identities across rings: native5B00/5AE6 dispatch
shots by radius to fixed pools90B0/9170/9230. Such a permutation draws enemies
outside the pool scanned for their visible ring, making shots miss them.
Run tools/test_survival_collision.py: every parked position, single/double
shots, rotated angles, misses, actual BCD awards and no duplicate/cohort awards.
The preserved b41af3e964d8 source-built package must reproduce that defect with
--baseline; the current package must pass. Do not infer shootability from a
forced all-target death fixture or a clear after parked enemies depart.

23B0 retains36 updates but caches9400 in C for the private23FA->30DB art call.
The only additional caller5100 forces a matching actor phase for initial seed
art, after its angle is set. Do not call30DB with the former global-frame assumption. It preserves BC, saves
it only on a matching animation phase, and uses exact page-bounded3D31/3201
lookups. Dead/effect paths still push BC and return through native2411; empty
and live paths skip that POP. Preserve the09E7=36 guard and both oscillator
lookups241B/243B. C is dead after22FC/22FF/2305 and the subsequent handlers
initialize their own operands; re-audit if adding a new consumer or caller.

Run tools/test_background_update.py for34 physical cases, exact game RAM and
ordered writes, captured slow-frame work, all phase/live/empty/effect paths and
complete-NMI continuation. The rejected compact layout exceeded16.5ms on the
Saturn2-warp tour; keep its preserved package as negative evidence. Its1137-cycle
cost reduction is a projection until complete new live tours also pass. Never
hide that failure by weakening the deadline or by reducing update frequency.

Survival attacks seek one native336D candidate group per free frame, bypassing
the ordinary90FE/912E idle timer; at most eight searches cover the36 positions.
Reset916E=0 at initial seeding, and set921E=1 for each direct ordinary search
so333A consumes one transfer without underflow on that path. Never scan/allocate while9010 is occupied. After all
entries,5106 checks9010 before5074 gives native924E orb requests priority;
even3481's busy-special fallback must find9010 free. This retains one ordinary
attacker and preserves native special/orb pools. Ordinary/chance rules remain.
Run tools/test_survival_start.py: naturally clear preceding board6, require the
entire ship-travel20/21 sequence with no center targets or enemy artwork, native
1BE0 completion and172E ship reset before0DA2 seeding, complete12 views before
combat and first attack within four combat frames. --baseline must reproduce
premature ship-travel appearance in preserveddfc5ba2bf548. Do not substitute
an incremented stage counter or generic object cleanup for ship completion.
Earlier c58083821fc6/20b3d2ae2906 fault evidence remains in preserved history.
Native3831->3938 reuses dead parked views for one-pixel code26 warp stars.
Do not mistake these for live center enemies or remove them. The start observer
allows only actor=0, code26 and colors4..7 after verifying the canonical producer
and its disjoint parked-enemy art; the recorder also verifies the one-pixel
sprite. Any live actor or actual enemy art during travel must still fail. Physical survival fixtures also cover every candidate group,
ignored idle timers, busy-slot suppression and orb-busy fallback allocation.
Historical background-only equality fixtures normalized R=27 at the former
2C86 sampler. Format4 retires that tap: adapt any such fixture to the new
sampler before treating it as current evidence. Changed controller instruction
history changes a legal sampled velocity. Keep exact RAM/write comparisons and
use untouched-R live tours for actual timing evidence.


## Deathless survival last-enemy award

The last ordinary enemy on a survival wave awards2500 if961D bit7 is clear
and the player is not dying; otherwise it stays1000. The separate5000 wave
completion award remains unconditional.961F is normalized per-player mode0/1;
961D is reset per regular stage and saved/restored with the player. Low961D
formation bits must not disqualify a clean wave.2AEB->5145 enters the existing
2ACA popup/500-point queue using index3/0: five/two packets, same final points,
orientation and popup lifetime. Normal orb/power-up handlers and score table
413D remain exact. Check pending death too:1857 changes F0 to fixed B4 before
22F3 expires enemy popups; FF is live, F0/B4/00 have bit0 clear. A resumed life
already has961D bit7 set. Do not award2500 during the death animation merely
because091A has not saved the death marker yet.

To fit existing chips, cold vector expansion now writes through HL, preserves
it across native RST10 word reads, and increments its inner loop inline.5145
is now scoring code, never a boot continuation. The fast quarter expander advances IX16 bytes and HL64 bytes per table;
51F2 restores the outer count and51F9 stores a word. All256 expanded words,9C00..9DFF ownership and pre-NMI order
stay exact.5052 resets961F before the valid total-stage phase test;9609/960B
have identical phase modulo4 across native24/256 wraps, paired player saves
and developer selection. Require the exhaustive physical stage/vector/score
fixtures, both players, all256 death flags and pending-death states, actual
BCD commits, both48-type timing tours and normal lifecycle regressions.


Relative progression warning geometry now uses fixed native-sized vectors.
Earlier speed-specific calibration is superseded by whole actor clocks.
Validate the common bearing offsets and sixteen discrete bins against ALL active
Entry/Bonus combinations, all retained fractions, both route signs, both
centering modes and all four bonus phases. Catalog IDs6/7 (Uranus combat),27 (Neptune chance) and30 (Uranus chance)
have only their global origin rotations normalized to the paired batch reference
so duplicate metadata can share safe bins; keep route bytes, per-enemy relative layout and launch waits.
Preserve the stored direction reference when a fitted arrow bearing changes
sign. The stage2 counterclockwise mask represents sweep policy, not the latest
arrow fit. Do not silently loosen the30-degree arrow bound or first-gate overlap
proof to accommodate faster speeds.

Early progression preparation:0E2F calls41D3 after native new-stage cleanup and
before READY waits. This preserves DE (including the original sound argument),
uses DE=FFFF to enter4194 in profile-only mode, then replays LD D,5 / RST38.
The stage helper discards its41A9 return ONLY for the declaredFFFF sentinel;
all native parameter records have D<60. Native parameter calls still copy all15
bytes and advance900E normally. BC is dead before3AF2 reloads it at3AFD;
HL is immediately reloaded at0E32. Keep the256 early-call canary tests: no
parameter, phase or actor-identity writes are allowed. Refresh CAP_LOAD_PROFILE
inside stage preparation too, so direct chance selection gets the correct
spacing/caps without first executing a combat frame. PROG_INIT is3349,
PROG_STAGE_PREP is A6B0 and SPEED_CLOCK is A680. Firing one-hot DATA is9F10;
4ED1 is no longer its location. Stage preparation never expands vectors;
boot expands all eight native tables once and clears retired cache9F18/19.


Historical vector-scaling relative-ramp evidence is docs/RELATIVE_PROGRESSION_RESULTS.json:
sourceed0be3b8a34f/archive7cd49b22567c.42 unit tests,138142 tuning checks,
67478 capacity checks,11008 physical origins/arrows,124 cleanup cases and
436207616 fractional geometry cases pass. All six15000-frame runs have zero
resets/invalid bullet speeds/aims/helper writes, but timing still fails: natural
peak17.856ms; selected runs reach21.224ms including developer setup. Nested
entries remain, and Board25/97 raster audits find13/122 gameplay tails.
Do not claim the older density-only no-clipping/no-nested results for this ramp.
Keep deployment/hardware export blocked. The ignored preserved candidate at
build/relative-progression-validation/ed0be3b8a34f contains source, chips, archive
and raw reports; before-vector-cache retains negative evidence. Geometry test
runners now read active pairs from JSON; future table edits must not silently
reuse the four-pair proof recorded here.

## Format4 encounter controls

Use docs/PROGRESSION_TUNING.md and progression.json for the seven per-loop
fields covering shot speed/spread, asteroid min/max seconds, beam min/max
seconds and beam width. Defaults are133% speed,100% aiming/width and null/null
native hazard intervals. Shot speed supports100..150%, spread/width100..200%.
100% aiming restores native current/lead selection and firing cone; larger
values add a bounded random signed fraction of that native cone, replacing
the historical fixed Nova aim lanes. Speed changes the actual fixed-point
radial velocity, not the firing opportunities. Preserve2CB5 and native lead
selection.2C7C now calls TUNE_SHOT_SPEED;2C82 is the eight-step TUNE_MUL.
Z80 R has only seven changing bits: double it before combining actor state,
and keep the fixed-work random mapping free of unbounded retry loops.

Interval pairs must be null/null or two ordered positive numbers. Quantize
asteroid waits to frames (maximum4.2075s) and beam waits to two frames
(maximum8.415s). Choose the first wait at stage setup and subsequent waits
at actual appearances; configured end paths must not reload them at retirement.
These are combat-clock start-to-start intervals. Native gates, active hazards
and pool ownership may delay appearances. Preserve native READY/travel/death
timer behavior and chance-stage exclusions. Never force allocation to meet a
configured deadline.

Beam width means endpoint chord distance at the native radius, not percentage
of angle. Convert the maximum using asin(sin(pi/8)*percent/100), rounded down
to angular half-units16..35. Sample one half-width per appearance and use it
for both endpoints and every native sweep phase. Keep the same three records,
endpoint shot/body collision, sweep hit/miss behavior and death animation.
Hooks are4852 (three bytes),4864/488F (five each),4900..4910 (seventeen) and
4A9E (six). Preserve native4855 continuation and4911 LD A,(933E); overwriting
the latter silently breaks sweep radii. Actual launch sound remains native.

Format4 packs eleven ten-byte rows into the132-byte immutable table, followed
by fourteen prefix-map bytes and eight padding bytes. Row bytes0..2 pack
overall cap/bullet cap,3/2-warps caps,1-warp cap/spacing bit6; bytes3..9 hold
speed coefficient, spread coefficient, asteroid min/max, beam min/max and
width-extra units. Prefix-map upper bits are private-slot counts, not spacing:
mask them before storing9EAD. Existing caps and thirteen/ten pools remain.

tools/encounter_tuning.py assembles encounter/runtime.asm to generate link
addresses; chip assembly includes the source itself. PhysicalFD84..FE53 maps
208 raw Z80 bytes to sharedA720..A7EF, andFE54..FF53 maps256 to9680..977F.
Treat both as code after boot; audited pre-allocation live scenarios found no
postboot writes. Main and Konami boot pages1,2,4,5,6,3 load these without extra
chips/memory/clocks. Preserve the finalA600 reload and warm IRQ context.
Mutable cache9E30..9E3B occupies the retired fourth private actor; never add
it to mover scans. Cleanup invalidates that cache. No tests may clear the
new9680..977F code while seeding game RAM. Fixture stubs remain9FA0.

Run tools/test_encounter_tuning.py for all256 profiles, warm/cold contents,
actual shot velocities/targets, timers, endpoint positions, all sweep phases,
real collision hit/miss paths and endpoint retirement. The live
tools/test_encounter_gameplay.py explicitly substitutes only table DATA to
exercise150% speed/200% spread/width and short hazard intervals; do not call
that fixture the shipped defaults. Require no resets, invalid shots/aims or
postboot code/table writes. Retain original-clock deadline checks, both CPU
ownership observers, default live/raster runs, death and idle/initials tests.
Record results in docs/ENCOUNTER_TUNING_RESULTS.json. Functional passes do not
override the existing timing failure or deployment block.

Format4 source1a7965c1d5b2 has15,642 encounter,103,121 capacity and138,142
progression checks passing, plus collision/score/death/idle/initials regressions.
The default15k-frame board7 run peaks18.764ms with18 overruns and12 gameplay
sprite tails; the explicit short-timer/wide-beam DATA fixture peaks19.133ms
with39 overruns. Neither has nested entries, resets, invalid shots/aims or
postboot code/table writes. Do not describe this build as timing-safe or
clipping-free. The final2cbbe90ee3e1 archive separately passed smoke and
encounter/progression/score-award fixtures; earlier full functional runs used
54b3751f0c17 with identical source and all twelve identical chip images.
Both complete archives and raw reports are preserved under
build/encounter-tuning-validation/1a7965c1d5b2.


Independent groups: `Random formations` in the20-column tuning workbook maps
to strict boolean `random_formations`, row byte2/cache9EAD bit7. Defaults No on
loop1, Yes afterward. Pick each group independently from regular catalog
0/4/8/9/12/13/16/18/20/21 or chance24..47; retain separate rules/pools. Repeats
are allowed. Normalize enabled regular counts to9 (36 total), chance10 (40),
survival6 (12+24). The queued pointer/catalog9B0C/9B2F survive until
release, which never rerolls. Do not write91FE during preview. Virtual+0A retains native route state1; real primary+04 captures its own
source vector during entry only. Settling/return states use native wave vectors
because4001 overwrites+04 with target angles. Secondary9477 and special/orb wave vectors remain native.
Test next-type queueing while earlier actors are moving, all loop policies,
all16 bins/signs, both sides, source counts and lifecycle cancellation. Boot
page6 now256 bytes (9680..977F, physicalFE54..FF53); total bootstrap1232.
NativeFEE8 sum is balanced only in156 bytes FF54..FFEF. Reject impossible
compensation; never bypass diagnostics. Do not seed fixtures over helper code.
See docs/PROGRESSION_TUNING.md for the allocation trace and unresolved timing.
