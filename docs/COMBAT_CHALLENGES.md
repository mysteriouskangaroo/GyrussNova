# Combat chance stages

Chance stages retain the original planet approach, planet name and travel
music, followed by a plain two-second **CHANCE STAGE** announcement.
Four formations/40 targets remain. Enemy movement is50% faster than the
original bonus stage; launch waits are25% longer (`wait + floor(wait/4)`).
Combined with the faster movement, this spreads enemies along their routes.
Regular-stage movement and launch waits are unchanged.

Enemies fire the existing coordinated spread with the same opportunity
schedule, cooldown, eight-slot pool and 100?133% inward bullet speed. Bonus
shots use minimum radius76; regular stages retain native911E. A bullet hit
immediately ends the challenge without costing a life. Enemy-body collision
stays disabled as in the original.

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
groups. Shared formation tables stay unchanged: helper0BEA returns native
waits for regular stages and125% rounded down for bonuses. Its scratch B is
safe because both callers preserve BC around initialization.

4F11 redirects only the challenge branch of vector movement to0BBC. One
movement tick always runs; alternate frames run a second. For entry actors,
that second tick also advances the segment clock and calls native26EF at a
boundary. It does not run another object pass, firing attempt, collision or
bullet update. All13 distinct bonus entry routes and both orientations are
compared through all segments at equal virtual ticks. Actual route motion
is three native ticks per two Nova frames.

Entry/departure handlers call2BB3, now permitting bonus fire with radius76.
0C04 runs native bullet updater2190 and checks player9000 after collision590E
before1857 can animate death.0BAF restores FF and enters results on a hit.
0BF8 requires both pending entry9601 and actual population9605 to be zero for
natural completion. Zero population between batches must not truncate play.

Both exits call native0E43, clearing actors/shots/output shadows before91AE.
Earned-hit917E, power-up930E and per-life orb counter900F survive. Native0DBA
initializes the following wave; no fake population is needed.

Results use the native BONUS label and numeric total, without the hit-count
multiplier row. Partial totals use the same BCD-hundreds display; perfect
retains the native leading1 and zeros for10000.0D11 queues the original award
once while entering results: partial thousands plus100?900 remainder, or ten
1000-point commands for perfect. BCD917E is consumed with RRD and cleared;
934E marks a perfect award. Native0685 commits each player's score/display;
1617 keeps extra-life accounting. No scoring value or threshold changes.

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
radius boundaries, between-batch completion, partial/perfect result setup
and same-frame no-life hit cleanup.

`tools/test_chance_motion_score.py` compares 2434 samples across26 complete
route/orientation traces, proving150% movement. It executes 82 actual native
score-handler cases: every0?40-hit outcome for each player, including perfect.

`tools/test_combat_challenge_gameplay.py` runs three complete games. Observe
uses real joystick/fire only. Hit moves one naturally launched bullet onto
the native collision orbit. Complete removes enemy shots at collision entry
to exercise four-group completion. The latter two are declared RAM fixtures.
Checks cover firing/travel,40 targets, no life/state debit, committed points
within five frames, sound commands, cleanup and subsequent regular play.
`tools/test_chance_audio.py` checks actual mixer recordings for audible music
and a complete fade before advancement. Screenshots confirm the plain banner
and static results. These do not establish subjective audio quality.

Retain firing, actual bullet travel/live speed, orb placement/appearance,
title/attract and multi-wave difficulty regressions. Reports bind to source,
scripts and complete archives. `CHANCE_PLANET_TRAVEL_VALIDATION.json` records the restored-travel revision;
`CHANCE_STAGE_V2_VALIDATION.json` and `COMBAT_CHALLENGE_VALIDATION.json` retain
the superseded variants. Emulator
checks cover their stated scenarios; interactive gameplay and physical-board
timing/chip review remain necessary.

`tools/test_chance_travel.py` adds a canonical-versus-Nova comparison using
ordinary joystick/fire only. Each native travel update records the player
progression counter, planet radius, caption countdown and background selector.
Require identical native counter/timer/background sequences and travel duration, planet
name/erase commands, tune29 and the shorter post-travel banner. Screenshots
must show the planet approach as well as the banner and result. The source compacts the bonus result/payout code to make room for caption
handler0C9B, banner initialization0C70 and wait0CA0. Existing movement, hit,
spacing and pending-formation helper addresses stay unchanged. The complete
native0CB6..0CF6 span is live and remains byte-identical: credit-prompt calls,
a text record and borrowed video constants all depend on it.

A rejected candidate reused0CB6..0CF6 and broke380E's borrowed background
sprite count0CC2=03, producing measured NMI overruns. The delivered build
preserves that entire span and its consumers, rather than suppressing timing
assertions. Other confirmed dependencies include credit calls1043/105A and the text
pointer at40BE. Both structural guards and source-built
unit checks now require the entire region unchanged.

The travel observer includes9013, the native fractional radius retained by
1C32. Earlier gameplay changes can leave a different fraction, so integer
radius alone can differ by one pixel. Require the same00C0 fixed-point radial
increment on every tick, including16-bit wrap, from each recorded initial
fraction. This distinguishes inherited state from a change in travel speed.
