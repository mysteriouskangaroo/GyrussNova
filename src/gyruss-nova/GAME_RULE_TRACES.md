# Gyruss Nova gameplay traces

Mars approach `4B68 -> table4B70 -> 4CCA` retains a native integrity sum
embedded in planet drawing. `C0 + sum(06E0..07DF)` is added to total lives
`9600` and must be zero. The earlier score/HUD source changes left this sum
at `58`, adding `18` hex (24 decimal) without refreshing the HUD. The next
Earth stage's command6 then showed those 24 new spares. This was reproduced
from a last-life state in the preserved complete source-built package.
The build now enforces sum `40` and the unchanged native calculation.
The score letter lookup uses base `4DDC-10` with its original index, removing
`SUB10` without changing any fetched glyph. Its terminal `JP0796` leaves
`07DB..07DC` unreachable before the fixed chance-star loop `07DD`; `07DB`
holds generated compensation. Public digit entries and native planet/life
instructions remain fixed. See [the diagnosis and tests](../../docs/MARS_LIVES_FIX.md).

Current score representation:0685 applies native413D awards to five-byte
P1/P2 scores9B30/9B35, then14A3 compares/copies all five bytes into940B..0F.
0755/075F/0769 draw eight-character fields using existing glyphs3362/4DDC.
1428/143E/1476/15A0 initialize, display and rank five8-byte entries at9B40..67;
9411/9413 preserve native initials RAM/video cursors.5F73->14C4 clears both
player scores on new game. Death/turn paths preserve them.1617 reads the same
low-score BCD digits from their new addresses and keeps the original extra-life
tables. Historical9663/9666 references below describe the preceding build.
See docs/EIGHT_CHARACTER_SCORES.md for carry/wrap, allocation and coupled-check
evidence and source/archive-bound tests.

Target: variation of the Konami 1983 parent. Canonical anchors below derive
from source-built Ghidra listings and the pinned MAME hardware driver; they
are an initial analysis, not a complete disassembly or proof of spare space.
Current feature-specific traces and validation are maintained in `docs/`.

## Progressive regular formation-clear score

Native `2A7E` decrements the current entry group's remaining-kill count at
`91FE`. Only its zero transition reaches `2A84` and the existing clear cue.
`91AE` then separates regular and chance awards. Nova `2A8D` retains the
per-wave increment of `935D`, which `35FA` also reads for scheduling, and
uses independent per-player `961E` for the new 1,000..5,000 bonus by 500.
The 32-byte stage save restores this index across turns; `0917 -> 2AA6`
clears it on death before the save. Native `2E96` initializes it on new game.

`2ACA` selects a native-sized score popup and queues bounded native 500-point
commands through `RST38`; `2B2C` retains popup state, orientation and the last
packet. Foreground `05F7 -> 0685` commits the real BCD score. The original
award table is unchanged. Chance `2ABD` retains its native planet-based
award and does not advance the life counter. See
[PROGRESSIVE_FORMATION_BONUS.md](../../docs/PROGRESSIVE_FORMATION_BONUS.md)
for source/graphics allocation, integrity dependencies and test limits.

## Per-frame caller and sprite handoff

Reset0000 jumps04EA. Main VBLANK NMI0066 jumps0103. At0111-012B it toggles
A700 parity, asserts A701, clears A702, calls0244 to copy output-shadow records
from9800 into the selected A000/A200 buffer, clears A701 and asserts A702.
These are shared physical RAM aliases of sub6700-6702. This order is a timing
contract; density changes must not stretch one side past the other's window.

NMI014F-016F samples/complements physical inputs into942D-9431. At0184 it
dispatches942B&3 through four inline pointers018A, using RST30. RST30 pops
the inline table address, indexes a little-endian pointer through RST10, and
jumps to it. Nested mode/substate tables need explicit Ghidra seeds. The
normal active-game handler08B3 calls1857 (player),1F30 (player firing),324B,
2190,22F3 (object updates),4516 and4816 among other work. Other modes/stages
have different call schedules; this is not the only live update path.

Sub reset vector pointsF000. It initializes DP=42 and SP=4800, enables IRQ
and waits atF0B6. IRQ F0B8 branches by flags/parity, waits on6701/6702 and
builds/interleaves queues. F6EE feeds hardware sprite RAM4040-40FF using
scanline0000 and queue counts. F695 handles the other buffer. Do not replace
this raster multiplexing with an assumed single list of on-screen sprites.

## Player input and bullets

1720 chooses the complemented P1/P2 shadow942F/9430 using9407 (flip/player
orientation), returning it in A. Player update1857 uses IX=9000 and IY=9800;
input movement is mapped through1D1F, angle/state lives in the9000 record,
19A1 maps angular components through5DDA, and191F/1A15 assemble output pieces.
1952-199D selects one of32 five-byte orientation records at5EAD and updates
four display pieces. Each record combines graphics attributes and four code
bytes. This is a verified sprite-definition entry point, not spare art.

1F30 rejects the A7FD gate, distinguishes live input via9669 and calls1720.
Four RLCA instructions move physical fire bit4 into carry; RL(90CE), AND3
and CP1 detect the rising edge. The live non-edge path at1F50 performs CP3
then unconditionally jumps204A; it does not allocate another shot there.
The attract/no-live-input path1FC2 uses a929E timer rather than physical fire.
Trace all callers before changing cadence or adding held-fire behavior.

1F5C requires player9000=FF, then checks three logical shot records at9300,
9310,9320 (16-byte stride). A free record gets FF and sprite shadow starts at
9900 (8-byte stride between logical shots). Single-shot initialization writes
radius28, player angle, attribute08 and code5B. When930E is nonzero,2008
initializes paired shots, stateFE, with angles player-3/player+3. 204A updates
the same three logical slots: FF/FE choose single/paired paths,21xx advances
the radius by5,2D1A supplies collision work, and2170 retires shot state/output.
Three logical slots does not mean three hardware sprite entries in paired mode.
Changing bullet density requires auditing this pool, its paired display usage,
collision work and the sprite scheduler together.

## Enemy movement, layout and aggression

22F3 ->2339 explicitly updates object records9010..90A0 through2518, paired
with output shadows9810..9858 at eight-byte strides.23B0 handles additional
objects from90B0 onward. These are observed pools, not a claim that every
object in9000-93FF has been classified or that all slots can be repurposed.

2518 tests the record's leading state. StateFF dispatches by byte+0A through
13 pointers at2541-255A (targets26BE,26CF,2735,280A,2978,29AB,275B,463A,
4713,477E,2661,25F3,261F). FE uses other transitions, including special
types7/8. Other values enter2A2B. These are behavior states, not yet a named
enemy-species enumeration.

26EF uses route selector byte+05 masked7F to index little-endian pointers at
577E, then route step+06 doubled to read a two-byte entry. A normal entry
writes angular value+01 and companion value+07, then increments+06. Selector
bit7 mirrors the angular value. FF changes behavior state+0A to2 or4 based
on91AE; FE selects state5 and initializes+0B=C0. This establishes the route
interpreter and terminator semantics. Route lengths, valid selector range,
companion value meaning, entry-wave ownership and all motion states still
need to be traced; do not rewrite the table as a guessed coordinate list.

324B gates formation-to-active movement using player state,9605 counts,
924E and91DE/913E, timers921E/90FE/912E, and an eight-group pointer table336D.
It scans candidate records and transfers data into a free active record with
16-byte object and eight-byte shadow strides. This is an attack-release
control point. Exact stage/difficulty timer setup and enemy-shot scheduling
remain open; changing a single timer is not yet justified.

Asteroid-specific type identity, spawn eligibility/count, collision ownership
and complete lifecycle are unresolved. Do not label generic slots or special
types as asteroids based only on appearance or one state value. First capture
an actual asteroid scene and link sprite codes, record state and caller PCs.

## Native integrity constraints

04EA startup sums256 bytes0F10-100F, subtractsB3 and branches to3785 on
failure. The build enforces this and preserves the complete routine. Additional
native additive checks occur at01C6 (37A8+256=3F),01E1 (3900+240=1E),13AC
(4BC7+256=C8),1B77 (0560+256=9E),258E (0BC0+256=31),2E2C (1550+256=8C),
3513 (1C58+256=AD),410D (0071+256=09),4C6D (0D50+13=40). All sums are
eight-bit and are enforced from assembled chips. The last begins A=50, so
sum40 yields its compared90. Do not bypass any branch to make a change boot.

Other loops use code/data sums to derive942B/942C state instead of explicitly
failing: examples1581,1FF3,427A,4404,4569. A future edit to their input ranges
can alter gameplay dispatch even when ordinary checksum tests pass. Service
and secondary-CPU diagnostic reporting also require further review. No free
compensation byte or safe allocation has been established.

## Next evidence for the planned variant

Audit all route/formation entries and map them to observed waves; finish
behavior-state and enemy-species classification; identify asteroid records;
trace enemy firing/collision and stage/difficulty settings; catalog sprite
codes/palettes; then measure logical pool use and per-scanline/frame deadlines
under the densest native scenes. Preserve scoring and sound throughout. No
new feature may assume unused code/art/RAM or an expanded chip/board target.

## Chance stages

See [the cross-function trace](../../docs/COMBAT_CHALLENGES.md).0B71/0B9A
retain native planet label, approach timing/geometry and music29.0C70/0CA0
provide the plain120-frame announcement.0BE9 selects stock/125% launch waits
from9B2D bit7;4F11->0BBC selects stock/150% movement through bit6 at0BC4.
Loop1 uses stock for both; later loops retain the accelerated settings in
progression.json. Live and forecast share0BDC/0BC4. The restored91AE veto at2BFC
forbids bonus enemy shots.0C04 retains590E because its alternate-frame59D7
branch tests PLAYER shots, while enemy-body collisions remain excluded.
Do not remove that shared pass: a previous candidate finished with zero kills.
0BFC requires both pending9601 and population9605 zero between four batches.

0C2A clears objects and draws unchanged awards.0BAF/0C23 restore the static
100 x earned-count row before0CF7->0D14 consumes917E on the first refresh.
That queues all points once through native0685. No countdown or tally/gun
sounds;0C98/0CF7 hold the complete510-frame tune/fade.0D42 onward is native.
Scores, capacity and physical sound chips/tempo stay unchanged.

0CB6..0CF6 remains exactly native. Credit handlers1043/105A call its flash;
380E borrows sprite count03 at0CC2, and pointer40BE addresses text0CDA.
Banner initialization fits0C70..0C96; caption/wait uses0C9B..0CB5. Compact
refresh at0CF7 leaves room for44-byte award helper0D14. Keep all integrity
checks enabled and update only traced unreachable compensation bytes.

## Emulator development stage jumps

[Developer controls](../../docs/DEVELOPER_CONTROLS.md) redirect a single
active-state RST10 pointer read to native0DBA. That routine clears actors and
projectiles via0E43, updates fleet bookkeeping09D2, increments total9609 and
cycle960B, wraps its24 route sets and initializes regular/chance state.
960A is a separate difficulty/velocity index, capped17 on regular stages;
bonus stages do not increment it. At a24-stage wrap,0DD5..0DF2 derives a new
base through repeated SUB24 with E=5,8,11,0. Selection reconstructs this
sequential state rather than only changing the displayed board number.
The256 native-initialization reference is produced from assembly-built code.
No keyboard, Lua or external state injection is needed by the physical ROM.

## Three warps and reflected entry formations

See [complete implementation trace](../../docs/THREE_WARP_FORMATIONS.md).
Raw cycle0/1/2 now means normal/left-right/top-bottom, with chance at3.
0DF3 NOP aligns9609;4F3F adapts original table/text readers by-1 modulo24.
5152 rows reuse each planet's first-wave records, and4F16 uses its entry-speed
table.4F48 mirrors angle;4F65 toggles native routebit7 so26EF reflects every
heading.4F37's equivalent two4EDB calls supply the48-byte adapter budget.
Preserve4EC5 diagnostics, native fractional phases, cocktail rotation, pools,
score, sound and every integrity path. See the full-route/register tests.


## Wave music selection

089A selects the special native intro at cycle0;08AD is the resume entry
that skips the special case. Native RST30 table08A5 points at5DBC/5DC2/5DC8/
5DB6; their borrowed commands are26/27/28/25. See docs/WAVE_MUSIC.md for
the reconstructed native indexing and the Nova raw-phase correction.


## Warp-caption color row

25AC selects one of three4-byte rows25CF..25DA, indexed by regular stage
phase and9400 flash-mode bits.25C2 writes22 attributes from8334 stepping-20.
The native total+1 phase must become raw total for Nova's three-warps cycle;
phase3 otherwise enters text25DB and changes glyph-bank/flip flags. See
`docs/WARP_CAPTION.md` and the reproducible25AC Ghidra annotation.


## Stage-scoped orb recovery

091A and 164A store 80 in 961D after the first death and C0 after later
deaths. Bit 7 disables the deathless bonus immediately. Scheduler 2305
rejects bit 6, allowing the first replacement group. The per-player
save and 1FCE restore preserve both bits until 0E11 clears them on the
next regular stage. Native formation value 4 sets neither bit.
Life setup2E3E cancels pending924E while the marker survives. See
`docs/ORBS_AFTER_DEATH.md` for scope, storage proof and regression evidence.

## Shared entrances and queued advance warnings

355E->0320 reuses one queued formation choice. NMI5C1F->1136 tries004F's
eligibility helpers during the current group's entry or initial stage caption.
1146/0410 computes the next pointer with a temporary960D increment restored
before returning;91FE/913E/populations and live actors stay untouched.9B2F is
the independent next-group count. Native3530/35CA still controls allocation.
At release0320 clears9B02 and applies the queued transform without rerolling;
357D->5CA6 emits native appearance command6 on that frame.26BE is native9000,
and048C->0BE9 returns native waits (chance stock/125% by profile), without warning delay.

53A1 foreground computes one bounded cue through26EF/4EDB and native radius/
trig projection. Inner gates cross parameter<=168 (24..25px), projected at24px;
outer gates follow the actual inward111px ship-orbit crossing (parameters40..44),
excluding the radiusFF placeholder.525A centers the cue inside its crossing
sprite;53D0 separates overlapping paired cues.
The center placeholder before that wrap is not an outer entrance. NMI publication
captures all cells before drawing and keeps the cue until release/cancellation.
Cleanup restores matching code/color21/2F only, preserving later native writes.

Live3581 retains actor+02/+03;0BBC still reads the global9400 movement phase.
The forecast instead zeros virtual fractions and uses one alternating reference
phase. Each type's four discrete bins are proved against every actual256x256
fraction pair, both native chance phases/signs/centering modes and paired-source
staggering. No live fractional reset or movement-clock change is needed. The
exhaustive independent model checks actual sprite overlap and <=30-degree heads;
native fixtures/live gate observations separately verify the physical code.

5318/5666/54AC decode24 packed bin bytes at1540..154B/1550..155B; IDs i/i^2 share
bins. Each nibble is an8-unit angle, metadata bit2 adds4, random bits6/7 choose
angle/opposite.02F4 composes wave/cocktail and the storage adapter follows.
The20th storage alias is chance27->25, rotation160/reversal. Native borrowed
154C=1F and154F=29 remain exact;1550's sum expected operand2E37 is recalculated
with the original loop and reset branch retained.004F..005F uses unreachable
vector padding while0060..0065 retain05C9's native XOR input.

1FF3 independently adds the128-byte1556..15D5 sum to mode+94, writes942C and
advances080B. Preserve sum6C with unreachable155C; changing only2E37's expected
sum otherwise sends resume to an invalid state.405C XORs256 bytes2DED..2EEC
and adds4067, jumping0192 on failure. That range includes2E37, so expected4067
changes to27 while the loop/failure path stay exact. Failing it from foreground
unwinds the NMI stack and resets; this was caught before deployment. The builder
guards both overlapping ranges and all instructions/failure destinations.

54F8 uses measured signed direction offsets, negated by routebit7, plus the
forecast gate angle.03F8 packs48 profiles into24 bytes;551D holds16 base arrow
codes (base+1 opposite curve),552D six emanations. Opening Neptune remains
curved in all three reflections.56 owned bank1 codes,48 mapped state bytes
9B00..9B2F and all populated chip/object limits are unchanged. Secondary36BA
entries retain their original native transforms/waits/fractions without cues.
35A8's bounded3760+2*ID lookup remains;312 output-copy bytes/order now cost529
extra T-states. Native integrity checks and failure branches remain enforced.

4F37 calls4EDB once and jumps4EF6 to apply the unchanged DE/BC increment again.
Retain1536 arithmetic/register/flag comparisons,4EC5 diagnostic behavior,
complete native paths and dense gate/full-fire tours below16.5000165ms.

Result sound boundary:5C5D appends to the9543 FIFO;5C22 drains one per NMI.
A proved active-play03 may drain after0C2A but before the jingle. Observers
retain that exact prefix and reject new result gun/tally enqueues or any gun
after jingle start. Warning work changes no sound ROM, score or game sound.
See docs/RANDOM_FORMATION_ENTRANCES.md and its bound validation record.

READY erase381C selects the native caption through40A6, then382C writes83
to each glyph without a color write. After respawn, a queued warning can cover
those cells. The former02A4 loop skipped a changed glyph, leaving21/2F behind;
bank1 code83 renders the reported gold bar.02AB now retains the glyph XOR in E.
The loop releases its own color on a changed glyph even during live blinking,
while the E|C test restores the saved glyph only when E=0 and cancellation C=0.
A later native color and changed native glyph each survive independently.
The124 physical cleanup cases and observer-only native READY negative/control
scenario exercise both ownership dimensions, including the post-READY screen.

Autonomous movement4ECB masks9B2D bits2-3 directly into44A2 indices4/8/12,
or reads the native960A index for zero. One lookup falls into4EDB; the old
4AD2 helper remains intact but is not called by this hot path. This preserves
all vector values while recovering NMI margin: the earlier stock-bonus
candidate exceeded16500.0165us in dense regular-stage combat. Keep the
negative source-built package, all-preset arithmetic fixtures, and both live
tours when reviewing subsequent timing changes.

## Spread-out orb awards

After3481 increments900F, values1/2 identify the original groups and3 identifies
both the random-three group and all later random-four groups.928E is cleared
by allocation and increments per destroyed orb.2A4B now dispatches ordinary
orb kind2C through5192; power-up kind28 enters2AF1. Both routes use the same
spread counter when900F>=3.5172 clamps the old count to0..3, adds1 and enters
2ACA: glyphs2C/2D/2E/2F and3/4/5/6 native500-point packets yield the requested
1500/2000/2500/3000. Neither961E nor935D advances. Native popup state20,
orientation48/88, lifetime, score commits and power-up collision setter22C9
are preserved.

The native opening-orb handler moved from2B03 to2B04. Two ADD(HL) operations
withHL930E replace its old B-based count+2*power computation; the normalized
flag, clamp and all five2B22..2B2B table pairs stay exact.2AEB's last-enemy
award and the opening power-up award share a tail. The removed state3C write
was immediately overwritten by2B2C's unconditional20 with no intervening call
or shared-memory consumer. The opening power-up retains its native packet/glyph. The later deathless
survival rule redirects2AEB through5145; normal last-enemy1000 is now two500
packets, and a clean survival last enemy is five500 packets/2500 with glyph2E.

51D2 folds regular phases onto identical first-wave pointer rows23/3/7/11/15/19;
chance rows2/6/10/14/18/22 stay unchanged. Both0410 (preview) and3551 (release)
call it, preserving B's batch index. C is scratch before actor transforms.
Unselected duplicate rows4/5/8/9/16/17 supply exactly48 bytes for the helper
and the two orb selectors. Secondary515A/516A/518A/51B2/51CA references remain
data and retain their original vector rows. All48 catalog pointers and256
secondary cases are checked.3551 lies in34A3..35A2, so unreachable34FE now
balances its operand change to the native XOR ED. All integrity loops and
failure branches remain intact; the full-program compensation is rebuilt.

The scoring fixture verifies2232 calls and12544 actual native BCD commits,
including all256 spread ordinals, both players/orientations/power states and
power-up orb kinds. Separate edge calls preserve the native last-enemy award.
Declared live fixtures seed a later group, hold ship hits until the group is
scored and set its departed actors to nativeF0 together after9601 clears.
They enqueue6000/9000 with actual popup checks and complete-NMI timing; they
do not patch score, ROM, PC or clocks. Ordinary spinner play, canonical control,
both48-type tours and READY cleanup provide independent regression coverage.


## Survival-wave entry and completion

0DBA advances the regular phase and clears old objects.0E2C->517C retains
9610=0 and calls5052: regular phase2 after opening Neptune selects961F=1;
4171 refreshes per-player mode and restores all36 C/D targets via35AF/51B2
without resurrecting them. These hooks create no live targets or sprite views.

0D97 calls1BE0 until A=0: only then is ship-center travel complete and172E
resets the ship. Earlier9609 increments and states20/21 are still the previous
wave's transition.0E3F keeps native5C9A and must not create targets or artwork.
After172E resets the ship,0DA2->5139 seeds12 targets.5139 replays native
LD A,(5859);0DA5 still writes942C=4 and executes the unchanged round-end sum.
The next new-level frame includes the complete ring before the warp caption.
Death/resume enters4 directly, bypassing0DA2. F1's native0DBA still goes through
ship arrival, even when960C=0 bypasses caption38AE. No Lua seeding is needed.
5100 forces matching-phase30DB art after setting each angle;512F resets916E.
No combat actors are allocated until active play; captions/music stay native.

08C5 calls 9A00 to load the loop caps and run 324B. While 9601 is nonzero,
5080 routes normal entries to 3530 and survival to 5117. Survival 5122
uses 9010 only when free, sets 921E to one and probes a group at 3280.
Private entry attackers still share the configured cap.

With 9601 zero, 5080 sends both modes to 3257. Pending orbs have priority.
Otherwise 3263 compares the previous mover count 913E with limit 91DE and
starts a burst of 912E transfers when 90FE expires. At each life or phase
setup, 4171 calls 5074 to clear 921E and 90FE before restoring parameters.
This prevents a one-transfer remainder and its delay from carrying into a
new life. The player death marker 961D still governs orb and score rules.
509F/5106 lift the entry reservation after the last formation. Native
32EE transfers the parked identity and its view to a free moving slot.
22F3 counts movers before parked enemies, preserving the total population.

50C2 initializes six entries in
9030..9080, and50B2 waits only on those six. Forecast/release keep four cohorts.
Native27AD returns escaped IDs12..35 to compact native center slots.
50ED/50F0 use each ID's unchanged3760 coordinate-table row directly; all36
native positions are used once, retaining identity order: the twelve seeds fill
the inner ring, then escaped entries fill the middle/outer rings.37F3 suppresses survival
reinforcements so secondary allocation cannot overwrite an independent attacker.
The chance903E difference is dead:3604 is behind91AE's veto and2E54 clears it.

2A4B's exact48/88 test saves two bytes for2A7C->5092, which excludes survival
center deaths from91FE while preserving native cohort/normal/orb awards.
09A6 retains native population/pending/special completion gates.09CA->50D9
queues ten0406 awards, restores960C=FF and advances through0DBA.05F7/0685 commits
5000 points;961E/935D remain independent. Chance0E69->5152 clears961F and
replays5C88. See docs/SURVIVAL_WAVES.md for vector RAM, dead A/S/Z/PV pointer
results, overlap compensation, exact-package tests and physical-board limits.

Parked player-shot collision590E->59D7 dispatches three shot records. Single
shots5B00 and double shots5AE6 select a fixed radial band, then5B1A/5B2D/5B40
scan twelve records at90B0/9170/9230 and their9860/9890/98C0 outputs.5B9E checks
liveFF and angular overlap, writesF0 and queues native0401 (50 points);05F7/0685
commits the award. A survival identity permutation across rings broke this
assumption: visible coordinates moved, but radial pool selection did not.5110
now maps each identity to its original3760 row. The collision code, tolerances,
parked score table and ordinary-wave behavior stay native. The physical shot
fixture reproduces the old defect and checks all36 slots, both shot modes,
rotated coordinates, misses, score commits and no repeat/cohort awards.


23B0's compact-center update keeps all36 native slots and both oscillators,
but23FA now calls30DB with cached C=9400.30DB's XOR/AND7 phase predicate is
identical to the original masked comparison; it saves BC only on a match.
Effect paths retain their outer BC save and native2464->2411 return. Empty/live
slots skip that POP, preserving stack balance. Direct3D31/3201 lookups retain
every art/color write. The former C phase is dead after22FC:22FF/2305 use A,
4516 does not consume C and subsequent handlers initialize local operands.
See docs/SURVIVAL_WAVES.md for exact-package write-order comparisons and the
rejected16.831380ms scene that motivated this bounded optimization.

## Deathless survival last ordinary enemy

2A4B first excludes existing score popups, entry-cohort deaths and special orb
kinds. Only9601=0 and9605=1 reaches2AEB.5145 forms the no-death bit from
~961D rotated left, ANDs normalized961F, then506A ANDs current player9000.
At this expiration caller, FF is live and F0/B4/00 are pending/inactive death:
1857->1A4B turns F0 into fixed B4 before22F3;961D bit7 is saved later at091A.
Checking only961D would wrongly reward a last enemy expiring during death.
A new life already retains the stage death bit, and stage entry has no carried
live shots. Index3/0 enters2ACA for2500/1000 and native2B2C popup state20.
The5000 completion path50D9, per-life961E, per-wave935D and orb awards remain.

Cold expansion now saves its HL destination around native RST10; BC and IX
retain their loop/source roles, and DJNZ inner advance is inline.5145 is no
longer a cold vector continuation. All256 actual RAM words must still equal
canonical source-built vectors before NMI, with no later vector writes.
