# Combat chance stages

The ship reaches the planet at twice the original speed. The planet name and
travel music follow that timing. The **CHANCE STAGE** announcement still lasts two seconds.
Each stage has four groups of ten targets. Column H in the
[tuning workbook](../GyrussNova-Tuning.xlsx) adds regular formations to
randomized chance stages. It is enabled on trip three. Each non-Earth source
planet has a 50% chance to supply a regular formation. Earth always supplies
a bonus formation. A regular formation uses its own entrance, movement
geometry and warning glyph. Chance speed and launch spacing still apply.

With column H enabled, all four groups use the destination planet's
bonus sprites. For example, a regular Mars route on Jupiter displays
Jupiter's bonus ships. With H disabled, groups one and three use the
planet's sprites and groups two and four use the shared fighter sprites.
The renderer reads the current stage policy and group number because
the preview may already hold the next group's route.
See [progression tuning](PROGRESSION_TUNING.md).

Bonus enemies never fire. Native enemy-body collision remains disabled.
Player shots still hit and score: the shared590E collision pass must remain,
because its alternate-frame59D7 branch checks player projectiles. Removing
that call silently produces zero kills even though the stage still finishes.

Results show and apply the earned points immediately, without a countdown or
tally chimes. The full score tune plays at double tempo during a 255-frame
hold (about 4.2 seconds). Partial clears earn 100 per hit. For all 40 hits,
the result award is 10,000 on loop 1, 20,000 on loop 2 and 30,000 on loop 3. This is separate from the [per-formation awards](PROGRESSIVE_FORMATION_BONUS.md). See [sound-command analysis](SOUND_COMMANDS.md).

## Source and state flow

At `0B71`, the planet approach shows the destination until arrival and starts tune
`29` after the `15` sweep. Both the ordinary flight at `0D97` and planet
approach at `0B9A` update the star field once per frame and call `1BD8`.
That helper runs up to two original `1BE0` motion steps and exits immediately
on arrival, preserving the shrink, turn and fractional radial wrap. The
displacement calculation at `1BC3` loops its last four shifts to make room.
`tools/test_chance_travel.py` checks both flights with the 255-lives DIP
at difficulty 1. Measured warp time fell from 155 to 78 frames. Planet
travel including setup fell from 290 to 146 frames.

The final motion tick queues caption erase0320. In the same update,
0C70 clears the panel, draws original CHANCE STAGE text0114, restores the
player and sets120 frames.0CA0 refreshes background/player during this plain
banner, erases it and requests the native35 cue. A one-frame state16 advance
then enters active17. The player gun is suppressed during banner and results.
The old four-second banner and its text animation are not restored.

The picker at `9719` draws a planet once for each preview. When the
spreadsheet enables both random groups and mixed chance stages, it uses
one more bit from the same draw to pick the source family. It always uses
the bonus family for Earth. The icon bank follows the queued catalog ID.

The unpacker at `5676` expands the launch descriptor once for the preview
and release. Each stream stores four packed offsets. A five-ship stream
starts with its base angle and route, then applies the four offsets. A
four-ship stream uses just the offsets. Chance mode expands both streams
to five, so every stage has 40 hittable targets. Combat keeps its original
counts and launch waits.

The movement selector at `4F11` uses the incoming actor's own source vector.
For a regular formation on a chance stage it applies two increments per
native movement tick and doubles both components for further ticks in
the same update. Bonus formations and exits keep the standard vector.
The preview runs the same selector. The spreadsheet still controls the
chance clock and launch spacing independently.

Entry/departure handlers call2BB3; the restored91AE veto at2BFC rejects all
bonus enemy fire. Regular911E radius gates are unchanged.0C04 retains590E,
player control/fire, formation motion and accounting, without the unneeded
enemy-projectile updater2190.0BFC requires pending entry9601 and actual
population9605 both zero; gaps between the four batches must not end a stage.

Completion calls native0E43, clearing actors/shots/output shadows before91AE.
Earned-hit917E, power-up930E and per-life orb counter900F survive. Native0DBA
initializes the following wave.

Partial results restore the original100 x earned-count row and total, drawn
once by0BAF/0C23 before the award consumes917E. The displayed information
stays in video RAM throughout the jingle. For perfect results, the stage
reader at `5A93` selects tiers 1 through 3 at zero-based stage thresholds 0, 24 and 48.
The nine-cell perfect total starts at `8692`, centered below the planet and loop message. Partial scores show **FAILURE BONUS**. The partial
calculation keeps its original alignment. The result routine draws the tier
digit through `1714` and stores the
remaining number of 10,000-point payments at `934E`. The full total is
visible immediately. Each of the first one to three calls to `0D16` queues
four 2,500-point awards and consumes one payment. Partial results consume
the BCD hit count at `917E` once. The existing `0685` and `1617` routines
handle player scoring and [life milestones](LIFE_COUNTER.md).

0C98 jumps to the common result refresh at 0CF7. State 18 runs for 255
frames and goes directly to 0D42 for cleanup and advancement. State 19's
second hold is no longer needed.

## Capacity and protection

The changes use existing chip capacity. The first sound Z80 chip carries
the faster audio code. No additional RAM, graphics or actor slots are needed.

Unreachable0C97 preserves delayed sum0BC0..0CBF=31; padding34FE preserves
XOR34A3..35A2=ED. Discarded low-ROM operand5FB0 balances the full-program sum.
All native algorithms and failure branches stay enabled.5C82 borrows sound35
from unchanged DEC(HL) at09C8 after0C27 moved; original queue/gating5C4A and
borrowed player-shot cap3504=03 remain intact.

## Validation

`tools/test_combat_challenge.py` executes source-built packaged Z80 fixtures:
all six challenge sets, both orientations, unchanged regular waits, firing
radius boundaries, between-batch completion, partial/perfect result setup,
static kill-count/total display and repeated-refresh protection against double payout.

`tools/test_chance_motion_score.py` compares 2434 samples across26 complete
route/orientation traces, proving both100% and150% movement. It executes 254 score cases covering every 0..40-hit outcome for both
players at all three tiers and eight extra-life milestone checks.

`tools/test_combat_challenge_gameplay.py` runs observer-only games at
difficulties1/5/8, requiring zero bonus enemy shots, four groups/40 targets,
player kills, double-speed travel, static results, points committed within five
frames, full music, cleanup and subsequent regular play. No RAM injection
is used in these scenarios. `tools/test_chance_audio.py` checks captured PCM
for an audible tune and completed fade before advancement.

These source/emulator checks do not establish physical-board safety or replace
interactive gameplay. See the retained versioned validation records for exact
source/package identities and the scenarios actually exercised.

## Perfect bonus messages

The Nova build reads the first sheet of
[GyrussNova-BonusWins.xlsx](../GyrussNova-BonusWins.xlsx). Each row contains
a planet, a loop number from 1 to 3 and a message. Use Meptune, Uranus,
Saturn, Yupiter, Mars and Earf once each per loop. Row order is immaterial.
There is no header. The compiler accepts English letters, spaces, exclamation
marks and straight apostrophes. It capitalizes the text, centers each line and
splits longer messages at the word break closest to the middle. Each line
holds up to 24 tiles. Missing, repeated or invalid entries fail the build.

The main Z80 requests a message once at banner entry. The active player's
zero-based stage at $9609 selects the destination even with randomized
formations. The request uses bit 7 of $A7F6 to distinguish it from boot
pages 1 through 6. The normal zero-request IRQ path at $F7C0 is unchanged.
The Konami-1 handles the request at $E800 in the former fill between the
angular tables and reset code. The 18 records occupy $E8C0 through $EC1F with a 48-byte
stride. Each stores two rows of 24 tiles. The sub CPU supplies the constant
addresses, colors and terminators when writing the 56-byte message to
$61C8 through $61FF, shared with the Z80 at
$A1C8 through $A1FF, then acknowledges the request. The last paired sprite
view ends at bank offset $1C7. Neither sprite conversion nor the Z80 copy
uses these text bytes. MAME maps the whole chip and shared range in the
[pinned driver](references/mame/gyruss.cpp).

Perfect results queue text IDs $19 and $44. The second record starts with
a terminator when the message fits one line. Both outcomes clear the same
rows before stage advancement. The first record always covers the entire
**FAILURE BONUS** area. The existing score tier, payment and hold routines
still govern the award.

Run `python tools/test_bonus_wins.py` after a local build. It selects boards
with the developer controls and supplies the hit count at results entry.
MAME executes the banner transfer, queue and cleanup. The test checks both
rows during the 255-frame hold, perfect score tiers and cleanup across all
18 bonus boards and one partial result per loop. Screenshots are under
`src/gyruss-nova/build/bonus-wins/<loop>/snap/gyruss/`.
