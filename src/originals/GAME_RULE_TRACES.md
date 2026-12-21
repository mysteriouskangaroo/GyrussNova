# Initial gameplay analysis

## Three spinning-ball groups

Native request2305..2329 is optional: frame9400&7F=0,9601=0, population9605
between3 and17,961D<2 and960E=0. Thus rapid clearing can skip the group.961D
increments after death091D and can be assigned>=4 by35EC..3601 from935D; it
is not solely a death count.3257 also tests9605 before pending924E, preventing
allocation at zero population. Completion09B1 checks only9605, so it can end
a wave before a pending group is serviced. The Nova variation's required-orb
change is traced in [GUARANTEED_ORBS.md](../../docs/GUARANTEED_ORBS.md).

08B3 ->324B ->3481 reserves actors9070/9080/9090 and shadows9840/9848/9850.
Capture player9001 in926E, set kinds0/1/2, stateFE, handler7 and countdown4F,
and add3 to9605.463A dispatches4649's pointers to464F/4668/4686.470A starts
24-tick handler8.4713 applies23 angular steps-1/0/+1 before474F starts route9,
overwriting+06/+07. Kind1 checks930E for power-up artwork and exit kind28;
ordinary exit kind is2C. This group is separate from special4516 and trio4816.

960E resets at wave/life setup2E51;231F uses it to cap groups per wave. It
cannot track appearances across a life. Native player-record900F has no
identified consumer: player handlers use00..0E; actor-phase+0F loops start9010,
and sprite+0F addresses980F. Cold57DC and new-game2E96 bulk clears cover900F;
ordinary wave/death setup does not. See local Ghidra/source annotations and
the variation's [allocation and behavior review](../../docs/RANDOM_SPINNER_CIRCLES.md).

46D4 XORs34A3..35A2, adds13 and conditionally resets04EA; required XOR isED.
427A subtracts sum4683..4782 and operand4288 from942B; canonicalF2+0E=00
preserves state. Player shooting2008 also borrows3504=03 as a slot count.
Build guards enforce these dependencies; canonical reconstruction retains the
preceding source-built CPU bytes.

The difficulty and enemy-shooting cross-function trace is now in
[GAME_RULES.md](../../GAME_RULES.md), including firing-window/cooldown
formulas, progression-table selection and movement-dependent lead aiming.

Target: unmodified Konami 1983 parent. Findings below are from source-built
Ghidra listings and the pinned MAME hardware driver. This is the initial
analysis, not a complete game disassembly or evidence of spare capacity.
No scoring, sound, graphics or behavior change has been implemented.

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

Additional traced paths:4C15 XORs0100..01FF and requiresA9; failure jumps0066.
4FB5 seeds A with byte0000 and adds0000..5FFF (byte0000 counted twice),
requiring00; failure stays at4FCC.056F XORs3778..37F7 then adds operand057A
(stock10), requiring00 or jumping1845. That operand is also inside the1B77
sum and4569's negated128-byte sum055E..05DD;4569 adds9F to produce state07
in942C. All these paths are now structurally enforced. The variation's
coupled copyright edit and otherwise unrelated ROM-byte borrowers are traced
in docs/COPYRIGHT_NAME.md and the reproducible Ghidra annotations.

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

## Round-transition integrity and displayed-text dependencies

0DA8 sums128 bytes0500-057F (DE0500,BC8000), then SUBC9/JP NZ0000. This
is reached through gameplay substate21 at0D97 after its countdown. 24CD XORs
two256-byte blocks0500-06FF and ADDD3 must return00. Preserve these checks
as well as056F's text XOR. An intermediate copyright edit to057A caused the
reported first-wave reset; final variation leaves this whole block unchanged.

Text is also protection input:00F9 expects A=EE in863B;3523 uses M=3A in861B
to derive mode1;24E4 compares867B before writing A7FF;3911 checks three more
letters. Check every displayed-cell reader before moving or recoding glyphs.
1581 subtracts sum24C1-25C0 from942C then XOR1E; the variation's24E0 borrowed
zero and24E8 comparison are balanced so that sum remains unchanged. Detailed
local proof is in Ghidra labels and docs/COPYRIGHT_NAME.md.

35AE uses3760+2*object09 for formation-coordinate fields0C/0D. The table has
36 entries before copyright37A8, but challenge-wave IDs36-39 also pass through
3581. Their copied coordinates therefore overlap text. 91AE selects route
completion state4 at271C/2727 during the challenge, bypassing formation states
2/6 and their coordinate consumers. Native-read auditing in tests/gameplay.lua
covers2402/240B,2771-27E9 and330E/3314 for these IDs. Do not infer from these
unused copies that the formation table or title record is free capacity.

## Challenge entry and exit

The approach's six-way planet renderer at `4B68` dispatches through `4B70`.
Mars selects `4CCA`, which seeds `A=C0`, sums all 256 bytes `06E0..07DF`,
then adds the result to the active total-life byte `9600`. The required sum
is `40`, making the delta zero. This is an integrity dependency embedded in
planet drawing, not an extra-life award. It neither resets on a mismatch nor
requests a life-HUD redraw. A changed input can therefore alter lives during
Mars approach and become visible only after the bonus, at the next regular
stage's command6 HUD draw. The canonical assembly names this exact native
routine; the shared Ghidra seeds follow all six planet-table destinations,
and source builds enforce both its instructions and input sum. No original
CPU ROM is used for the check.

Challenge960B indices2,6,10,14,18,22 select four ten-actor lists through5152.
Each(angle,route,wait) triplet initializes3581;26BE decrements actor+08 before
entry movement. Some tables also serve regular stages. Entry35CA waits for
all active slots to clear before the next batch. Population9605 can briefly
reach zero while entry9601 remains set; native918E=15 masks that interval.

Active0C04 calls1686,590E,1857,1F30,324B,22F3,1617 but not enemy bullet
update2190. Entry/departure handlers do call2BB3, which vetoes91AE shooting.
5921 collision writes player9000=F0, while5943 inhibits enemy-body collision
for91AE. Result0C2A clears91AE, compares earned-hit917E with BCD40, and
0CF7 pays the original partial/perfect awards before native0DBA advances.

Sound helper5C82 borrows35 from0C27. The active/result handlers overlap
delayed checksum0BC0..0CBF=31; preserve readers and checks when relocating.
Local instruction evidence is in the reproducible Ghidra annotations and
canonical assembly.

## Bonus route clock and score accounting

26CF's entry movement and26EF's segment initializer consume actor+07 duration
and+05 route pointer. Thirteen distinct bonus routes serve all six challenge
sets; each ends FF, not FE. Vector movement4F16 branches through4F11 when91AE
is set. Advancing only velocity without the segment clock changes the route;
equal-tick comparison must include position fractions, heading and duration.

Native command4 handler0685 selects score9663/9666 by9662, adds BCD values
from413D (indices2..10=100..900,11=1000), and updates displays/high score.
Original0CF7 decrements917E up to three times each eight frames, queues100?300
and plays sound13. Perfect934E first contributes100, then counts99 further
hundreds for10000.0D42 performs native result cleanup and advancement. The
canonical reconstructed instructions remain behaviorally unchanged.

## Planet approach before a challenge

0E69 requests native sound15.0B71 selects the planet name from960B, queues
music29 through5DCE, initializes1B86 and sets background FB.0B9A calls3831 and
1BE0 each frame; the150-frame timer erases planet text0320 while travel can
continue.1BE0 first consumes player900C (FF down through EB);1C32 initializes
planet shadow9810 at36 and1C90 advances its native radius/steering. Completion
returns zero. The original then has a six-frame transition and240-frame
CHANCE STAGE banner; Nova preserves the entire approach and shortens only
the following banner. Detailed local instruction traces remain in canonical
Ghidra and reassemblable source.

## Live code/data in the bonus text area

0CB6 flashes a100-cell color rectangle and is also called by credit handlers
1043 and105A.0CDA is a text record referenced at40BE.380E reads0CC2 as sprite
count03 for background3804. Replacing that operand indirectly expands work
and overflows the renderer budget, even during earlier regular waves. These
code/data bytes are not free after removing calls from bonus handlers. The
variation now preserves the complete0CB6..0CF6 span, with a structural guard
and a source-built equality test. See Ghidra annotations for further borrowers.

## Planet formation cycle

The canonical program starts total9609 and cycle960B at0. Native0DF2
classifies `(total+1)&3==3` as chance, while38C9 draws the warp count from
`(cycle+1)&3`. Thus the initial Neptune waves are phases1/2 (two/one warps),
then chance phase3. Later sets begin at cycle3/7/11/15/19/23 and run three
regular waves, then chance. Stage23 explicitly names Neptune.

3530 selects four group pointers per cycle row at5152;3581 consumes count
and(angle,route,delay) records. Heading interpreter26EF uses routebit7 to
map heading to128-heading, reversing angular velocity while retaining radial
velocity.4F16 selects the entry-speed table, and4F37 adds both increments
twice. Konami1 F273/F2DC uses E000 radii and E400/E600 signed-magnitude trig.
With the driver's sprite coordinates and ROT90, display X follows cosine and
Y follows sine: left/right reflection is angle128-angle; top/bottom is-angle.
Player/cocktail rotation is180degrees, commuting with either reflection.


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

## Inner/outer entry and whole-formation orientation

3530 selects four batch pointers from5152.3581 assigns initial angle, radiusFF,
route selector+05 and wait+08.26BE waits without movement/fire/collision, then
enters route state1.26EF consumes(heading,duration) pairs;26CF advances their
clock and calls4F16.4EDB independently adds angular into IY3:IX2 and radial
into IY0:IX3. Adding one shared initial angle rotates a complete batch; route
bit7 maps heading to128-heading, negating angular velocity only. A whole-path
reversal also negates the initial angle. Relative angles and waits belong to
the batch, including paired streams and compact fans.

The native renderer'sE000 radius table mapsFF to8 screen pixels and00 to180.
An initially negative radial increment moves outward from the center; an
initially positive one wraps to the outside edge and approaches inward.
Neptune/Jupiter/Mars original first-wave batches are center arrivals;
Uranus/Saturn/Earth begin outside. Saturn chance groups1/3 start inside and
2/4 outside; other chance sets begin outside. Earth pairs share first launch
waits and opposite route bits. Neptune pairs are staggered; Uranus distributes
angles across a compact fan, rather than nine unrelated entrances.

Main301B cold-clears9800-9FFF. No other native9B00-9B2F data consumer was found
in the static/live audit for the variation's transient cue state; stack samples
stayed9FE0 or higher. Native05A1 draws bank1 title data from3398..345B and05BD
uses bank1 blank83: bank1 is shared artwork, not general free capacity.
Detailed variation allocations and tests are in
`docs/RANDOM_FORMATION_ENTRANCES.md`; canonical program behavior is unchanged.

The title drawer has another integrity dependency before it reaches its copy
loop.057F adds256 bytes40A0..419F, then058A adds E5 and058C jumps to4876
unless the result is zero. The protected range includes the4171 stage-parameter
loader. Its native sum is1B. Passing reaches058F and draws28 columns by7 rows
from3398..345B, using bank1 color25. This is separate from the24CD title-block
XOR and from preservation of the glyph bytes themselves. The Nova loader
refactor exposed this dependency: an incorrect sum can suppress the entire
logo without a startup reset. Keep both the fixed arithmetic/failure branch
and an actual cold-boot196-cell logo observation in regression checks.
