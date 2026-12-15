# Random spinning-ball circles

Orb appearances are now required on regular waves, including rapid clears;
see [guaranteed orbs](GUARANTEED_ORBS.md). After losing a life, wait until
the next regular stage for another group; see [death suppression](ORBS_AFTER_DEATH.md).
The placement rules below remain.

The fourth appearance onward now uses four orbs, exactly90degrees apart,
with a random group orientation. The first two groups remain original and
the third retains the three-orb random layout. Losing a life resets this
progression. See [current progression and allocation](FOUR_ORB_PROGRESSION.md).
The three-orb implementation details and evidence below describe the earlier build.

Keep the first two three-ball appearances of each life in their original
positions and motion. From the third appearance onward, choose random positions
around the existing circle with at least90 degrees between any pair. Continue
across waves; reset after death. This counts appearances, including unshot
groups, and does not depend on collecting the power-up or on difficulty.

Later groups approach on a common radial path and rotate together, preserving
their gaps. Individual spinning artwork, native departure routes, scoring,
power-up eligibility, object count and sound commands remain. Departure routes
can converge after the balls leave the circle; separation applies to entrance
and circling.

Native RNG1381 chooses an anchor. Two forward gaps64..95 angular units leave
a closing gap66..128, with256 units per turn. Layouts are unequal with random
full-circle orientation and bounded execution. This does not uniformly sample
every possible three-position arrangement.

## Trace and hardware allocation

08B3 ->324B ->3481 reserves the existing actors9070/9080/9090 and sprite shadows
9840/9848/9850. Kinds0/1/2 enter handler7 at463A, circle in handler8 at4713,
then depart through handler9 at477E. Middle kind1 checks930E for power-up artwork
and exit kind28 while unpowered; other exit kind is2C. These score identities
and collision/award paths remain.

Native counter960E resets at every wave/life setup2E51. Nova allocates900F as
a saturated0/1/2 per-life counter in existing mapped main-private RAM. Native
player consumers1857..1D1E, initialization172E, completion1B86 and diagnostic
127B do not use player+0F. Generic actor-phase loops and1756 start9010;
sprite-shadow+0F writes address980F. No direct or word-spanning900F reader was
found. Konami1 cannot access main-private900F. Cold57DC and new-game2E96 clear
it; death0911 calls34F7 to preserve930E clearing and also clear900F. Wave clears
preserve900F. Two-player turns follow death cleanup; diagnostics run outside
active gameplay.

Actor+06/+07 are approach/circle scratch until departure474F..475F overwrites
them. Nova stores each angle in+06 and separates entry/turn shape+07 from
unchanged scoring/power-up kind+09. Opening shapes0/1/2 preserve native motion;
later shapes all0 retain spacing. Generic dispatch2518 reaches these handlers
before ordinary route consumers. Departure restores native field values before
their route-counter/delay reuse.

Only main Z80 chips1/2/3 change. No extra ROM/RAM chip, object, sprite or artwork
is allocated. A fixed three-record loop fits the136-byte3481..3508 initializer.
IY is unused there; following2190 initializes its own IX/IY. RNG1381 restores
the active bank through EXX, and2190/2339 initialize their scratch banks. The
last unused gap sample is bounded. Canonical reconstruction retains preceding
source-built CPU bytes; it is never compared with supplied CPU ROMs.

## Integrity

- Native46D4 requires XOR34A3..35A2=ED. Unreachable padding34FE=80 preserves
  it; initialization jumps3500 and the death helper returns34FD.
- Player shooting2008 borrows3504=03 as its slot count.3500..3508 remain exact.
- Native427A subtracts sum4683..4782 and operand4288 from942B. Recalculated
  operandE9 replaces0E so the combined subtraction stays zero.
- Discarded read5FAF used00B5 in the initial placement build (00CE after the
  required-appearance change), before unchanged LD A,5A. The operand balances
  the whole-program sum without changing live values or flags.

The source build enforces these dependencies and exact chip sizes. All native
integrity algorithms and conditional failure paths remain enabled. Ghidra
comments are reproducible through tools/analysis-labels*.tsv and SeedGyruss.

## Verification

tools/test_spinner_circles.py runs96 actual packaged-code cases per tree,
covering counts0/1/2,32 player angles, both power-up states, approach,23 circle
updates and departure. Nova produced32 layouts and3296 circle samples without
spacing failures. Exhausting2645760 pairs through source-built Konami1 radial/
trig tables, for radii33..191 and gaps64..128, gives minimum axis separation17
pixels against16x16 sprite bounds: no overlap.

tools/test_spinner_gameplay.py runs ordinary real-input play and a separate
integration fixture that seeds900F=2 once before its first real group. Ordinary
observation never writes game memory. Ordinary play naturally reached three
random groups, six wave clears, challenge entry and two verified death resets.
The seeded run reached three random groups and three verified death resets.
Each observed309 circle samples, with no spacing failures, unexpected resets
or nested NMIs. Separate difficulty1/5/8, firing, travel, title and installed
checks are recorded in RANDOM_SPINNER_VALIDATION.json.

Source/emulator checks do not replace interactive play or establish exhaustive
physical-board timing and safety.
