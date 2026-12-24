# Survival waves

From Pluto's first **1 WARP TO THE PLUTO** (board7) onward, each planet's last
regular wave is a survival wave. Neptune's opening three waves stay unchanged;
subsequent loops include Neptune survival waves. Chance stages retain their
existing rules.

Twelve enemies fill the innermost center ring after the ship reaches the center,
as the new level's warp announcement begins. Four
formations bring six enemies each: **12 + 24 = 36 ordinary enemy identities**.
Escaped arrivals fill the remaining native center positions. During entry,
one native attacker can use 9010 alongside the six incoming enemies. Private
attackers remain subject to the loop's entry limit. Once entry ends, survival
uses the same attack bursts as other regular waves, including after a death.

Clearing the wave awards **5,000 additional points once**. The normal formation
bonus remains separate and progresses/resets as before. The last ordinary
enemy awards2500 if the player has not died on this wave, otherwise1000;
a pending ship-death animation also disqualifies the2500 award. A center attacker kill
cannot advance the incoming formation's clear-bonus counter. Losing a life
preserves completed entries and native killed-target state. Existing orb
progression/death suppression, power-ups, ordinary awards and extra lives remain.
F1 developer skip bypasses completion and does not award the survival bonus.

## Rings and entry timing

The center layout uses the game's unchanged36-position parking table at3760,
exactly as if normal formation enemies survived their entry. It does not create
additional large rings or place settled enemies near the player's orbit.

| Native center ring | Starting survival IDs | Incoming survival IDs | Native radius parameter |
| --- | --- | --- | --- |
| Inner | 0..11 | None | 240 |
| Middle | None | 12..23 | 216 |
| Outer | None | 24..35 | 192 |

The first twelve fill one ring; arrivals fill the next ring before the third.
50ED/50F0 retain identity order0..35, using each identity's native coordinate-table
row directly. The redundant36-byte identity mapping was reclaimed for the active
controller. Every native position is used exactly once when all36
survive. The native middle-ring angular
rounding is retained, including64/128/192 for its cardinal positions; do not
replace the table with evenly rounded angular math. Native shared angular/radial
oscillation, small center graphics, scoring and departure behavior remain.

The first trial used custom radii176/136/104/80/64/48 and spread the enemies too
far out. The corrected layout deliberately uses the original center formation.
The independent fixture reads canonical source-built3760 pairs and checks all
36 destinations, the12 initial outputs, escaped entries and per-player restore.

### Parked-enemy collision

The preceding compact version spread the first twelve identities across three
rings. This broke a native collision assumption:5B00 (single shots) and5AE6
(double shots) select the ring by radial band, and5B1A/5B2D/5B40 scan only that
ring's twelve fixed identities. Moving an identity into another ring made it
visible outside the pool checked by shots passing through that ring.

Keeping native identity order fixed that layout/collision defect without an
additional scan. A later [collision timing correction](COLLISION_AND_ATTRACT_FIXES.md)
updates radial tolerances for shot travel between alternating collision passes;
angular widths and parked identity order remain native.5B9E retains the liveFF
check, angular overlap, F0 hit state and native0401 score command (50 points).
The actual foreground BCD award and projectile consumption are tested; neither
forced target deaths nor kills after enemies depart prove parked shootability.

The first six source records of all four of the planet's regular entry groups
are used. Native reflection, randomized entrance/direction, record delays,
appearance sound and warnings remain. A paired group keeps its original
second-stream source offset: the forecaster retains the original record count,
even when only six are launched. Thus the second marker remains tied to the
actual second stream; it is not recalculated as the midpoint of six.

Entry slots are 9030..9080. During entry the reserved native slot 9010
seeks one candidate group per free frame, bypassing the ordinary delay.
Eight searches cover all 36 positions. The private scheduler shares the
entry cap and the separate asteroid keeps 9E20.

When entries finish, 5080 sends all regular waves to 3257. The same route
runs after a life is lost with no entries pending. A pending orb group gets
priority. Otherwise the normal difficulty settings determine burst size
(912E), delay (907E) and concurrent mover limit (91DE). Even two survivors
can attack together. No extra identities or scans are needed.

A new center release
never shares the frame that allocates a new cohort. The six-entry barrier
ignores independent center/special actors, so missed enemies cannot block the
next formation indefinitely. Native secondary reinforcements are suppressed
on survival waves to preserve the36-target contract and prevent overwriting
an independent attacker. Native orbs and special objects remain separate.

## Event and scoring trace

Fresh regular initialization0E2C->517C preserves9610=0 and calls5052 to cache
eligibility and native destination metadata only. The last unused byte961F of the native32-byte stage
block stores survival mode. Cold/new-game clears cover it and native player
saves/restores preserve separate values.4171 refreshes the mode after turn
restore.35AF->51B2 reconstructs all36 destination pairs (an idempotent operation)
without changing alive/dead state or identity; the other player's layout
cannot carry into resumed survival play. Chance0E69->5152 clears the mode and
replays native5C88, retaining planet travel and sound behavior.

The old version created live targets at0E2C while the preceding wave's active
handler was still finishing. Native3AF2 consequently skipped clearing their
stale code/color fields. Those views appeared during transition, then gradually
became real enemies as the phased art updater visited them.

The previous attempt seeded at0E3F when942C became20. That was still too
early:9609 already names the next stage while20/21 finish the preceding
wave's ship-center travel. New-stage counters alone do not mark visible play.
0E3F now keeps native5C9A and creates no center targets.

Now0DA2->5139 seeds12 targets after native0D97 has waited for1BE0 to
return A=0 and172E has reset the ship.5139 replays LD A,(5859);0DA5 writes
native state4 and the original round-end integrity loop still runs. The next
new-level draw includes the ring, before the warp caption. Death/resume enters
state4 directly and never uses0DA2, so it cannot recreate killed enemies.

Seeding only at38AE was rejected: F1 uses native0DBA but can leave960C=0,
which bypasses that caption call. The shared ship-arrival event handles both
normal progression and developer skips without injecting live enemies in Lua.
The rejected source-built d992db345943 package and its zero-seed live report
are preserved locally. The direct-skip density tests must still retain36 targets.

39F7 sets coordinates, then5100 forces each actor's matching phase through30DB
to complete every sprite view before copying. Native3831/3938 warp stars remain
in inactive views; these are not enemies. No formation/attacker is allocated
here;512F resets916E, not other global tails.324B->5080->5117 schedules combat
on the first active frame; native launch delays, captions, cues and music remain.

5080 retains native3530/3257 paths for other waves. Survival5122 checks9010,
sets921E=1 and enters3280's native candidate/transfer path, bypassing idle gates.
333A consumes that direct-search transfer count without underflow. The
509F/5106 single-slot restriction applies only during survival entry.
At phase setup, 4171 calls 5074 to clear the old burst remainder (921E)
and cooldown (90FE) before 5052 restores the mode and destinations. This
also covers the per-life path through 2E5D. The capacity regression seeds
a one-transfer remainder and a long cooldown, then checks sparse groups
with one to three survivors through the real scheduler.

50C2 selects six entry records and the shifted
base, while50B2 selects the six/ten-slot barrier. Forecast and release retain
the native four-cohort bound.50ED/50F0 select the target ID's native3760 center-position row;
native27AD transfers each escaped entry into its existing background identity.

37F3 now vetoes reinforcements using961F. For ordinary waves this preserves
the previous zero condition. On chance stages its possible903E write is dead:
903E's only reader3604 lies behind35DF's91AE veto, and2E54 clears it before
the next regular wave. No chance firing, scoring or entry behavior changes.

2A4B's exact48/88 attribute test is compacted to `(attribute-48)&BF==0`, true
only for those two bytes.2A7C->5092 decrements91FE for actual entry deaths;
survival9010/9020 center deaths leave that cohort counter unchanged. Normal
waves and opening/spread orbs retain their awards.2AEB now selects1000 or
2500 for the final ordinary enemy through5145/506A and the existing2ACA
half-thousand queue. Native last-enemy popup/lifetime remains; the default
1000 is two500 packets and clean-survival2500 is five.961D bit7 and current
player F0/B4/00 pending-death state guard the upgrade;961E/935D are unchanged.
The physical fixture checks every attribute byte, both modes and both pools.

09A6 retains the native population/pending/special gates and918E countdown.
Natural completion09CA->50D9 queues ten native0406 (500-point) commands,
restores960C=FF and proceeds through native0DBA. Foreground05F7/0685 commits
the real BCD score, high score and extra lives. The native score table and
independent961E/935D formation counters remain unchanged by this award.

## ROM space and exact movement tables

Everything fits the existing three8KiB main chips. The encrypted Konami1,
graphics/PROM and sound chips are unchanged by this feature. No clocks,
resident sprite records, projectile pools or output-copy bytes/order grow.

Eight native64-byte vector tables have exact quarter-wave symmetry. Their
eight positive words each now occupy128 ROM bytes at4FD2..5051, authored in
`scoring/vector-quarters.json/.asm`. Cold startup after native301B RAM clear
expands all256 exact words into mapped work RAM9C00..9DFF BEFORE NMI enable,
then continues at native05D7. No code executes from that data RAM. Live movement
uses the same lookup and fixed-point arithmetic; no decompression or extra
tick work occurs during play.

| Former table | Expanded table |
| --- | --- |
| 39F7 | 9C00 |
| 4F6F | 9C40 |
| 4FD2 | 9C80 |
| 5012 | 9CC0 |
| 5052 | 9D00 |
| 5092 | 9D40 |
| 50D2 | 9D80 |
| 5112 | 9DC0 |

All live37B9/44A2 selectors and direct1x/2x/chance callers use the expanded
addresses; borrowed4F6F=00 remains. Foreground stack begins9800 and grows
down; NMI stack beginsA000 and grows down. Canonical instruction analysis has
no direct9C00..9DFF consumers; computed cold clears finish before expansion.
Live observers reject every later vector write and record stack watermarks
across attract, play, deaths and transitions. Isolated test code moved to
9B80..9BFF and its stack to9EF0 to avoid corrupting the new table data.

The physical fixture compares actual boot expansion with independently
source-built canonical words and executes all2048 table/heading combinations.
Positions, BC/DE/HL, fixed-point H/N/C and tick counts remain identical.
Relocation changes the volatile A/S/Z/PV left by RST18's pointer addition and
its INC H on page carry. Every caller overwrites them before consuming them:
1249,1AC2,1C5B,25F3,261F,267A,26DF,2735,2761,2978,29BD,47C0 and2A48->2B41.
1C5E jumps to1C2E's LD A,FF/AND A. The comparison fixture validates those
exact address-derived volatile results separately, rather than ignoring an
unexplained register mismatch.

The former tables supply seed/decoder/controller storage. Redundant pointer
rows0/12/13/20/21 supply small helpers. Secondary36C9 aliases identical51AA
instead of51B2, retaining native vector selector12. Retired vector rows2/4 at
37BD/37C1 compensate the overlapping37A8 sum and3778 XOR; no live selector uses
them. Unreachable34FE retains the native spinner XOR. All native integrity
algorithms and conditional failures remain; existing title/full-program source
compensation is still enforced. No original CPU-ROM input or hash comparison
is used.

## Keeping the compact center update within the frame deadline

The first compact-layout candidate exposed a16.831380ms frame in the regular
Saturn2-warp scene. It is preserved as negative evidence under
`build/survival-layout-timing-rejected/c3015551f06f/`; it was not deployed.

`scoring/background-update.asm` retains all36 updates, their order, animation
phases, alive/effect accounting and output writes. It removes the unconditional
BC save for empty/live slots; effect paths still push BC and return through
native2411. The sole parked-art caller is now23FA. It supplies C=9400's current
frame to30DB; matched art updates save/restore BC internally, and unmatched
phases leave it intact.22FC's caller does not consume the former phase value
of C:22FF/2305 use A, and later I/O/game handlers initialize their own operands.
This is a private calling convention; do not invoke30DB without that cache.

The art helper uses the equivalent `(frame XOR actor_phase)&7` predicate and
direct page-bounded lookups at3D31 and3201. The global oscillator lookups remain
exact241B/243B entries; H24 is reused between them.09E7 remains36 and a build
guard protects the immediate36-slot count. No movement tick is deferred, no
enemy disappears, no animation phase changes, and no RAM/chip/clock is added.
Refresh-register randomness can select different legal speeds in later play,
as with earlier exact arithmetic optimizations; the existing bounds remain.

`tools/test_background_update.py` compares34 actual packaged-Z80 scenarios
against the rejected source-built candidate: captured RAM, a complete NMI
continuation, all eight animation phases and live/empty/mixed/effect pools.
It requires identical9000..9B3F RAM and ordered writes; the private volatile C
return is checked separately. The captured background pass saves1137 cycles,
about0.370117ms. Subtracting that cost from the recorded slow frame projects
16.461263ms. That projection supplements the new complete live tours; it does
not replace them or establish physical-board timing safety.

## Validation and limits

`tools/test_survival.py` executes eligibility through all256 boards, startup
expansion,2048 vector/heading calls, real ring/cohort allocation, concurrent
attacks, all36 retained identities, all256 death attributes, both-player
restore/score isolation, transitions and actual BCD commits.

`tools/test_survival_collision.py` executes590E against every displayed parked
position: single/double shots, three angular rotations including wrap, normal
and survival modes, hits and misses, actual native50-point BCD commits and no
duplicate/cohort awards. It requires432 hits and432 misses. `--baseline` runs
the same observer against the preserved source-built b41af3e964d8 package and
requires the old defect to reproduce. It is an isolated collision fixture;
real-input gameplay, density and timing checks remain separate requirements.

`tools/test_survival_gameplay.py --raster` uses the existing developer selector,
then native directional/fire inputs. It requires a survival clear, ten actual
award packets, chance and next regular wave, integrity returns and NMI timing.
`--escape --raster` additionally suppresses collision hits until all36 ordinary
targets are retained, then applies one declared native hit fixture. That is
density evidence, not observer-only gameplay or a shipping dependency.
`--stage` selects a later planet/loop for the same scenario.

`tools/test_survival_start.py` selects preceding board6, then naturally clears
it using native inputs. It requires the entire ship-travel sequence20/21 to
remain free of center targets and enemy artwork, native1BE0 completion and172E ship reset before
0DA2 seeding at the start of the new level, complete12 initial views before combat, and a first
attack within four combat frames. `--baseline` runs the same observer against
preserved source-built dfc5ba2bf548 and must reproduce premature appearance
during ship travel. Earlier late/cleanup faults remain in preserved history. This is not a forced-death
transition. Physical fixtures additionally exercise all eight starting candidate
groups, blocked native idle timers, occupied slots and orb-busy fallback.

The background-update full-NMI equality fixture normalizes R=27 once at the first
2C86 speed sample. Controller instruction history changed, so an unnormalized
sample may select a different legal bullet speed. All RAM and ordered writes
still compare exactly with this declared seed; native retries execute. Live
input/density/timing tours use the actual unmodified refresh register.

The raster observer examines every native queue tail before regional clamps.
A raw clamp does not necessarily discard gameplay. The observer records every
bbox-visible tail and separately identifies native26 one-pixel decorative
stars, tracked ship-death debris, and other gameplay pieces. Native1AEC seeds
14 harmless death particles into9900..9934, temporarily replacing the projectile
outputs.1A94 animates them with1AE2's five codes after the initial67;1B4D clears
them. Initialization/update/animation still match canonical source-built code.
Death completion now also clears the relocated shot pictures through1B6A;
see [Death cleanup](DEATH_CLEANUP.md). The native fourteen-particle erase and
checksum remain intact. The observer tracks those real entry points and also requires
ship stateB4, activeA7FD, the exact output index range40..4D, allowed codes and
low-nibble-only attributes. A code alone cannot exempt an enemy or live bullet.

The earlier wide-layout tests found16 clipped debris pieces on board23 and eight on board51,
in addition to decorative stars. These cosmetic losses remain native behavior;
the trial does not promise an unclipped death explosion. Require zero clipped
visible **gameplay** pieces, retaining raw, non-star and debris counts explicitly.
Never infer sprite safety from raw counts or screenshots alone.

Retain source units, canonical/Nova route/vector/secondary/progression tests,
both48-type warning tours, firing/orb/formation scoring and READY regressions.
The eight-entry candidate was rejected after late-loop NMI16.927ms; its earlier
cohort-plus-attacker release also exceeded16.5ms. The final scheduler separates
those allocations and uses six-entry groups. Validation records bind source,
exact package, scenario limits and installed payload equivalence in
`SURVIVAL_WAVES_VALIDATION.json`. Emulator timing and images do not establish
physical-board raster/input timing or that the image is ready to burn/install.

The added policy fits by keeping cold expansion entirely within4F70..4FAE:
HL is the output pointer, saved across RST10 indexed quarter reads; IX remains
the source base. Inner increments now run inline, reclaiming5145..5151 for
scoring. There is no runtime movement change or additional RAM/chip.5052 uses
total-stage phase, equivalent to the paired raw-stage phase on all native
paths. Physical fixtures compare all256 words and all256 stage selections,
and commit both players' last-enemy awards for all256 death-byte values plus
pending-death states. The separate5000 completion award is unchanged.
