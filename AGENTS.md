# Gyruss Nova project instructions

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
unrequested rule details now. Preserve scoring, score tables, award amounts,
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
through the normal flow to the configured MAME ROM directory, keeping the
first pre-build archive recoverable. Do not silently delete conflicting ZIPs
or loose sets. Installed tests must reject conflicts rather than load a
different set accidentally. Preserve backups and roll back failed deployment.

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

## Enemy firepower regression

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

The current coordinated spread is documented in docs/COORDINATED_SPREAD.md.
Use current player9001 plus the actor-phase lanes -21/0/+21/0; do not restore
the original900D movement lead while claiming ship-centred spread. Check the
actual selected target at2CB5, not just the firing-cone width. Test all three
lanes in live gameplay, wraparound and movement-state cases, turn direction,
and the retained opportunity/speed/capacity assertions. The compact population
cap depends on all19 parameter rows having slot counts<=8; keep the build
guard. The discarded compensation read5FAF remains confined to low ROM; its generated operand is recorded in each current listing.

The current wide-spread/speed contract is in docs/WIDE_SPREAD_SPEED.md:
approximately30 degrees either side, inward travel speeds100..133percent.
Velocity must affect the actual2190 fixed-point update toward the player
collision orbit28 from5921, not merely firing cadence or angular stepping.
Run tools/test_bullet_travel.py as well as the launch/gameplay regressions:
require actual displacement and ticks-to-orbit agreement, sampled speeds
above130percent and faster arrivals. Keep the source-build-only inputs.
The speed sampler mixes refresh with enemy angle, with threshold
169-floor(native low/3); maintain the proven35-iteration/12-sample bounds.
Run tools/test_live_bullet_speed.py to require the fast end in actual
real-input gameplay as well as fixtures. Retain observer taps in callbacks
throughout a run; a local variable used only at setup can be garbage-collected
and silently stop collecting evidence. Bind all reports to source/archive
identities before using them to approve deployment.

## Spinning-ball circles

See docs/RANDOM_SPINNER_CIRCLES.md. Preserve the first two appearances per life,
then randomize the same three actors with >=64 angular units between balls.
900F is the allocated saturated per-life counter; cold/new-game clears and
death0911->34F7 reset it, ordinary wave clears do not. Native960E is per wave
and must retain its existing meaning. Actor+06/+07 hold temporary angle/shape
only until native departure474F overwrites them. Keep+09 power-up/score kinds.
Do not change scoring, add actors, or expand any physical chip for placement.

Preserve native XOR34A3..35A2=ED at46D4 and its reset branch, borrowed player-shot
count3504=03, and state427A's sum4683..4782 + operand4288 =00. The padding34FE
is unreachable; helper34F7 returns34FD and initialization jumps3500. Re-audit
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
challenge exclusion, entry gate, upper population17 and native three-slot
reservation. Pending924E must block wave completion through09B1->2321, and3257
must service it before returning for zero9605. Never fake population counts.
Run tools/test_guaranteed_spinners.py and tools/test_guaranteed_orb_gameplay.py
as well as placement/gameplay regressions. Require actual group allocation,
busy-slot retry, completion after the group and no missing groups on ordinary
waves. Classify challenge clears from their native stage cycle:the result handler clears91AE
before the later stage-advance event, so that flag is insufficient there.

## Chance stages

See docs/COMBAT_CHALLENGES.md. Preserve four groups/40 targets,125% launch
waits (native+floor(native/4)) and150% movement through0BBC/4F11. Regular
movement/delays stay unchanged. Bonus enemies must NEVER fire: retain the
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

See docs/RANDOM_FORMATION_ENTRANCES.md and the source-defined48-entry catalog
at src/gyruss-nova/asm/formation-catalog.json. Preserve the regular normal/X/Y
transform, shared256-angle group rotation/reversal, radial motion, native actor
counts, stream spacing and launch order on regular AND chance stages.

Warnings identify layout family and the actual outgoing path at the
**outer first-visible origin or inner outward24px crossing**. Never use arbitrary96px outer/32px inner circles or the former fixed central badge,
the initial angle alone, or a self-referential preview-table comparison. Outer
routes turn while off-screen. Native3581 retains fractional actor+02/+03 state:
copy it into the forecast; do not zero the live actor. Use source-built native
radius/trig tables and first-entry sprite footprints, including centering and
wrapping halves. Keep markers small, on8px tile cells, behind gameplay sprites.

Foreground53A1 performs the bounded route forecast.26BE->565A holds only pending
primary entry countdowns. NMI1136 publishes the prepared result atomically.
Chance predictions alternate private frame phase, use native0BC8 extra-step
clock rules and publish on even real frames; scaled waitW gives first-motion
parity(W+1)&1 (90-frame lead; actual movementW+91 frames after publication). Repeatedly sampling9400 inside the fast forecast is wrong.

Keep the same mapped transient48 bytes9B00-9B2F and existing pools/chip sizes.
00/01 hold random state,02/03 timer/ownership,04/05 measured profile/packed storage metadata,
06/07 composed transform,08-0B projection/frame state,0C-0F source pointer,
pending state and bound,10-23 four saved cells,24-2E a scratch actor. Cold301B
clears9800-9FFF;0471->5552 initializes ownership/pending. Preserve9500 queues,
9800 output shadows and per-player saves. Copy the second leader at ceil(actor_count/2), including8-actor inner pairs.
Inner routes must be simulated to parameter<=168 (native radius24..25px);
project their gate at24px and require actual sprite overlap there.

Capture ALL original background cells before drawing ANY cue. Streams can
share or overlap cells. Stagger coincident/adjacent sources into separate rows
within the same compact source badge so both arrows remain visible. Keep the
emanation silhouettes. Use per-formation measured16-frame direction profiles,
16 upright bearings and curved stems, including all three Neptune opening
waves. The generic heading approximation and straight Neptune cues were
misleading. Calibrate with tools/analyze_formation_paths.py --calibrate against
source-built data; require a30-degree displacement bound, both route signs,
all fine angles, chance frame costs and retained phases. --replay must play all
456 complete actor paths plus72 reflected opening actors through actual native
26CF calls and compare every movement frame to the independent model. Observe
the displayed head against actual16-frame movement from the displayed gate in live play too. A matching
lookup alone is insufficient. Warning lifetime and common primary lead are
both90 frames, about1.5 seconds; keep native inter-actor waits unchanged.
Expiry/cancellation restores only matching warning code and
color21/2F; a later native write wins. Priority bit4 stays clear. Do not claim
a warning is correct merely because its initializer angle matches its icon.

The catalog proves19 storage aliases with the pure tools/formation_model.py
transform. Reconstruct each original record and guard every primary pointer.
Secondary36BA selectors also read those tables: preserve their original native
wave transform, geometry, delays and fractions through the secondary storage
adapter, without adding random orientation/warnings. Test all32 selections,
four phases and both cocktail sides. Reclaimed data includes1136-114E,
3346-3361,4ABB-4AD9 and the documented high-ROM aliases; preserve neighboring
4AB3-4ABA art data and all other readers. Code is in asm/warnings/ includes;
build validation permits only those scoped source includes, never binary input.

Keep the same56 assigned bank1 tile codes, excluding native145 logo/blank codes
and blank83. Only those896 bytes in gyrussk.4 change. Preserve unrelated tiles,
sprites, Konami1 and PROMs.
Share identical family tiles to fit32 curved directional glyphs inside that
allocation. The48 packed profiles at03F8 contain a signed8-unit offset and
three-bit family;16 base codes551D plus1 select opposite curve senses, and
six unchanged emanation codes552D restore the original silhouettes. Profile
sign must reflect with actual routebit7; inner routes may reverse before their
gate, so calibrate curve sense there instead of enforcing the initial heading. Do not restore the heading64 shortcut.
Native RST08 starts at0008 and preserves BC; do not confuse preceding0007
with its entry. Scratch initialization must cover every consumed field; the
poisoned-field fixtures guard the segment/clock-only clear at52EB.
Keep the exact312-byte output copy and its376 extra
T-states, native zero4F6F and all original integrity algorithms/failure branches.
05F4->53A1 preserves the target-byte XOR and title check;1B81 compensates the
affected attract sum, unreachable0C97 the delayed chance sum, and discarded
low-ROM read5FB0 the full-program sum. Never bypass checks to fit new code.

Run tools/test_random_formations.py, tools/test_random_formation_routes.py,
tools/test_three_warp_formations.py, tools/test_entry_warning_origins.py,
tools/test_secondary_formation_aliases.py, tools/test_formation_assets.py and
tools/test_formation_warning_gameplay.py with and without--walk. Retain relevant
firing/orb/chance regressions. Require all48 catalog entries, both directions,
outer first-visible and inner outward-crossing native footprints, overlap/expiry/death restoration, no live RAM
or art conflicts, native checksum returns/no resets, and NMI service below the
frame deadline on upper boards. Source builds and an opening-wave test alone
are insufficient. Bind reports to the tested source/exact package; finish with
a normal build/deployment and member-equivalence/installed-archive verification.

Dense entry timing:4F37 must reuse the DE/BC vector left by4EDB and jump4EF6
for the second identical increment. Repeating the entire lookup twice caused
measured16.77/16.84ms combat frames after the90-frame lead changed scene timing.
Require all1536 vector/register/flag comparisons, complete native routes and
both gate-observation and continuous-fire24-stage tours below16.500ms. Never
relax that deadline or count a destroyed actor as an observed gate crossing.

Bonus sound observers must distinguish enqueue time from FIFO delivery. Native
5C22 drains one command per NMI. Capture9543/count and its queued prefix at
0C2A: a shot already queued during active play may drain before the result
jingle starts. Require exact FIFO agreement and no new gun/tally enqueue from
result code, and reject any gun sound after jingle start. Do not classify a
proved pre-result command as an interruption or silently waive an untraced
sound. Keep sound ROMs and game sound behavior unchanged for warning work.
