# Combat chance stages

Chance stages retain the original planet approach, planet name and travel
music, followed by a plain two-second **CHANCE STAGE** announcement.
Four formations/40 targets remain. Loop 1 now uses the original bonus movement speed (0% increase) and exact
stock launch waits. Loops 2-11 retain50% faster movement and25% longer waits
(`wait + floor(wait/4)`). Both controls live in
[progression.json](../src/gyruss-nova/asm/progression.json), independently per loop;
see [progression tuning](PROGRESSION_TUNING.md).
Regular-stage movement and launch waits are unchanged.

Bonus enemies never fire. Native enemy-body collision remains disabled.
Player shots still hit and score: the shared590E collision pass must remain,
because its alternate-frame59D7 branch checks player projectiles. Removing
that call silently produces zero kills even though the stage still finishes.

Results show and apply the earned points immediately, without a countdown or
tally chimes. The full native score jingle plays before the following stage:
510 frames, about8.4 seconds including its fade. Awards remain100 per hit and
10000 for a perfect40 hits. The requested25% faster jingle would require a
sound-ROM edit; the user requires unchanged sound chips, so its tempo stays
native. See [sound-command analysis](SOUND_COMMANDS.md).

## Source and state flow

0E69 requests the native preparation/travel cue15.0B71 restores the canonical
planet label, tune29 and1B86 approach initialization.0B9A calls the native
3831/1BE0 updates until travel completes, preserving the150-frame planet-caption
countdown. The same geometry and radial progression run at native timing.

0C70 then clears the panel, draws original CHANCE STAGE text0114, restores the
player and sets120 frames.0CA0 refreshes background/player during this plain
banner, erases it and requests the native35 cue. A one-frame state16 advance
then enters active17. The player gun is suppressed during banner and results.
The old four-second banner and its text animation are not restored.

3581 reads `(angle, route, initial wait)` triplets through four pointers per
stage at5152. Challenge960B indices2,6,10,14,18,22 each have four ten-target
groups. Shared formation tables stay unchanged: helper0BE9 returns native
waits for regular stages and stock or125% rounded-down waits for bonuses,
selected by cached profile9B2D bit7. Its scratch B is
safe because both callers preserve BC around initialization.

4F11 redirects only the challenge branch of vector movement to0BBC. One
movement tick always runs; profile9B2D bit6 allows a second on alternate frames.
Loop 1 leaves it disabled. For entry actors,
that second tick also advances the segment clock and calls native26EF at a
boundary. It does not run another object pass, firing attempt, collision or
bullet update. All13 distinct bonus entry routes and both orientations are
compared through all segments at equal virtual ticks. Actual route motion
is one tick per frame on loop1, or three ticks per two frames on later loops.
Live and forecast movement share the same extra-tick gate at0BC4 and vector
tick at0BDC. The small helpers were rearranged within their existing owned ROM:
0BFC checks unfinished batches,53D0 separates overlapping markers, and525A
centers a marker. State16 reuses the existing JP080B at0B97 through a short jump.
No extra RAM or chip capacity is used.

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
stays in video RAM throughout the jingle; there is no countdown. Perfect
results retain the native10000 award rather than displaying an incorrect
100 x40=10000 calculation.0D14 queues the original award once on the first
result refresh: partial thousands plus100..900 remainder, or ten1000-point
commands for perfect. BCD917E is consumed with RRD and cleared;934E marks
perfect. Native0685 commits both players' scores, and1617 preserves bonus-life
accounting. No scoring value or threshold changes.

0C98 jumps to the common result refresh at0CF7. State18 and19 each wait255
frames, for the complete510-frame score tune. There are no tally chimes or
player gun. Native0D42..0E42 cleanup, advancement and protection remain intact.

## Capacity and protection

Code fits the existing three8 KiB main-Z80 chips. No new RAM, actor, bullet,
graphics code or chip is allocated. Konami-1, graphics, PROMs and sound chips
retain their prior bytes; no replacement sound chips are required.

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
route/orientation traces, proving both100% and150% movement. It executes 82 actual native
score-handler cases: every0..40-hit outcome for each player, including perfect.

`tools/test_combat_challenge_gameplay.py` runs observer-only games at
difficulties1/5/8, requiring zero bonus enemy shots, four groups/40 targets,
player kills, native travel, static results, points committed within five
frames, full music, cleanup and subsequent regular play. No RAM injection
is used in these scenarios. `tools/test_chance_audio.py` checks captured PCM
for an audible tune and completed fade before advancement.

These source/emulator checks do not establish physical-board safety or replace
interactive gameplay. See the retained versioned validation records for exact
source/package identities and the scenarios actually exercised.
