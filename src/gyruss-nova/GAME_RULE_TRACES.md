# Initial gameplay analysis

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
provide the plain120-frame announcement;0BEA increases bonus launch waits25%;
4F11->0BBC advances movement/route clocks150%. The restored91AE veto at2BFC
forbids bonus enemy shots.0C04 retains590E because its alternate-frame59D7
branch tests PLAYER shots, while enemy-body collisions remain excluded.
Do not remove that shared pass: a previous candidate finished with zero kills.
0BF8 requires both pending9601 and population9605 zero between four batches.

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


## Stage-scoped orb suppression after death

091A saturates native961D to80 while preserving native9600 life debit.
2305 rejects bit7;0E11 clears it on the next regular stage. Per-player copies
at092F/1FE5 preserve stage ownership across alternating turns. Native35EC's
nonzero test retains its meaning; formation-generated value4 is not death.
Life setup2E3E cancels pending924E while the marker survives. See
`docs/ORBS_AFTER_DEATH.md` for scope, storage proof and regression evidence.

## Shared random entrances and background cues

355E->0320 chooses a single rotation/reversal per primary regular/chance batch;
02F4 composes it with native wave/cocktail transforms.0454 caches delay kind
in C and applies9B06/07;0474 transforms the route;048C retains original/125%
waits plus60 warning frames. Secondary367A->53F5 preserves native geometry
through its storage-alias adapter and tags C80 for native delays. Both callers
preserve BC.

35A8 retains3760+2*ID coordinate fields without a general indexed helper:
IDs0..39 cannot carry past page37. This saves33 T-states per initialized actor.
Counted output copies retain all312 bytes in native order, with376 extra
T-states in the unchanged shared-buffer handshake. Group composition and
cached delay kinds keep observed upper-board work within the frame budget.

5C1F->1136 publishes prepared cues, then0280 updates/cancels them before native
sound5C22. State9B00-9B2F and56 explicitly assigned non-logo bank1 glyphs fit
physical RAM/art capacity. All cue colors have priority bit4 clear, so gameplay
sprites remain above them. See `docs/RANDOM_FORMATION_ENTRANCES.md` and its
validation record for ownership, route, timing and exact-package evidence.


## Actual-origin warnings (December2026 correction)

The old5399/570E fixed-circle preview tables did not describe native entry.
They rounded the launch angle before the route's off-screen turn. The current
foreground53A1 forecast follows26EF/4EDB with actual retained actor fractions
and native source-built projection data. NMI1136 publishes the small type and
outgoing arrows at the outer first-visible footprint or inner outward24px crossing; chance frame
phase is deterministic. Coincident/adjacent sources use separate rows and
background capture precedes all writes. See docs/RANDOM_FORMATION_ENTRANCES.md
for the state/code allocation, proved launch-storage aliases, preserved native
secondary geometry, integrity dependencies and required regression evidence.

54F8 reads each formation's measured direction profile from9B04. Signed bits7-3
hold the low-route offset, negated by the actual routebit7; adding the current
forecast angle gives the outgoing head. The16 base codes551D and base+1 give
both curve senses. Opening Neptune cues are curved, including phases1/2.
03F8 holds48 profiles,552D the six unchanged emanation codes. NMI publication
decodes the family once; timer03C8 and common lead049B both contain60.
The forecast clears only scratch segment/clock, then initializes fractions,
route,state and shadow.549E initializes virtual phase/bound;54AC selects real
leader phases and tail-calls5666, restoring the launch pointer. Second forecast
and bounded route loop share55E4-5621; secondary setup returns through5460.
All route prediction and arrow work remains in foreground. Exact312-byte
shadow copies, native pools, chip sizes and integrity algorithms remain.

Inner entry forecast now follows native clocks until radius parameter<=168,
then projects a24px gate (actual24..25px).5561 tests this crossing;5318 selects
the second stream fractional state at ceil(91FE/2), covering8-actor pairs.
The fixed860F/8610 center badge is retired. Arrows are fitted from that gate.
Common primary lead and warning lifetime are90 frames; chance parity remains
(W+1)&1 because the extra30 frames is even. Native routes are unchanged.

4F37 now calls4EDB once, then jumps4EF6 to apply the unchanged DE angular and
BC radial increments a second time. Neither native apply mutates DE/BC. This
removes a redundant lookup while retaining the same16-bit angle/radius sum,
final AF/BC/DE/HL and diagnostic4EC5 behavior. Rejected double-lookup candidates
measured16.769/16.844ms dense NMIs after the90-frame launch lead altered scene
timing. Validate the optimization with1536 source-built native vector cases
and separate full-fire / surviving-stream gate tours; do not waive the deadline.

Result sound boundary:5C5D appends to the9543-count FIFO;5C22 drains one entry
per NMI through5C38/C100. A queued active-play03 can be delivered after0C2A
begins results but before the queued score theme. Observer tests now retain
that exact pre-entry prefix and reject any new results gun/tally enqueue or
any gun command after theme start. This is a test classification correction,
not a sound-code or scoring change.
