# Continues and initials

After a player loses their last ship, they have ten seconds to continue. The left column shows **UP AND** on one line and **1P START** or **2P START** on the next. Hold Up and press the indicated button to choose **NO**. This works with zero credits.

The right column shows **ADD COIN** until a credit is available. Each accepted coin restarts the full countdown, including the first coin on a two-coin setting. Holding the coin switch counts once. Press the blinking Start button to spend one credit, or to resume for free on free play. Release a held Start before pressing again.

* Only the player named on screen can decide. P2 can continue alone for one credit. A retired player cannot rejoin.
* A continue restores the DIP starting lives and resumes the same player's saved stage through the regular turn restore. The completed score enters the rankings with three blanks if it qualifies. That player's score and progress toward their next extra life start at zero. The high score and the other player's score and turn stay intact.
* Declining or running out of time ends the run. A qualifying player enters initials before the normal handoff or game over. Clearing the third Earth bonus still goes through the ending and **ALL** ranking without a continue offer.

The offer shows **SCORE** and **TIME PLAYED** for the player who just lost
their last life. The clock stops while the offer is open. A continue starts
a new score but keeps that player's accumulated play time, including earlier
credits. Only finishing the third Earth chance stage pays the time bonus.

## Initials

Move Up or Down through A through Z and blank. The second and third positions also have a back arrow, one step Down from A. Choose it to go back one position. Press **Fire** or either **Start** button to confirm one selection, including the back arrow. Release and press again for the next selection. Buttons already held when the screen opens are ignored until released. Confirming costs no credits. Upright players share the P1 joystick and Fire button. Cocktail P2 uses the P2 stick and Fire button.

Holding a direction moves once immediately, then repeats after 24 ticks and every six ticks thereafter. The 60-second deadline keeps running while editing or inserting coins. On expiry the current letter is accepted, with a pending back arrow saved as a blank. Earlier scores win ties, including fifth place.

## Source and validation

The real last-life branch at `$0989` arms state 8 after the native player save. The three debounced coin paths converge at `$5C72`. The offer uses `$97C9..CB` for the tick divider, BCD seconds and previous Start levels. The confirm path inserts the score and stage with `$15A0`, refills only the current save and enters the same-player restore through `$13F4`. Decline and victory retain the native integrity check at `$427A`. Initials use the existing work area at `$9410..1A`.

On the last life, the game replaces the pending sound queue at $9543 with
one stop-all command ($00). This clears the looping ray, other effects
and music. An accepted coin input during the countdown still queues the usual
stop followed by the credit sound ($01), just as it does in attract mode.
The credit sound ID is explicit so editing the player message cannot change it.

When a player continues, the game recalculates the saved planet phase
from that player's zero-based stage modulo 24 before restoring the turn.
This keeps the chance-stage ships tied to the destination even if the
saved phase is stale. Mixed chance stages use the planet's bonus ships
for all four groups. Other chance stages use them for groups one and
three and use shared fighters for groups two and four. Random routes
and warning icons keep their existing selection rules.

The offer clears the live objects for both game modes. A solo death usually
leaves the center ships in play, so the solo resume path skips the ring load
at `$38C6`. Acceptance now restores the 36 saved slots through `$36E9`
before resuming. The active player owns the occupancy bits at `$90B5` or
`$90B6` with a 16-byte stride. Armor stays in the separate per-player table.
A two-player turn still applies its orientation during normal setup.
The solo test checks the live identities, armor, count and ship graphics
when play starts again.

The 28 launch records formerly used 820 bytes. Nova stores seven bytes per batch, ten shared templates and twelve pairs of angle/route deltas. The Z80 expands a selected group once into `$97D0..EE`. The preview and release read the same bytes. Secondary launches use the buffer synchronously. No per-actor movement or collision loop needs to unpack data. The source IDs in `formation-catalog.json` stay stable. The builder decodes every referenced group, checks its rotation and reversal against the catalog and verifies the secondary aliases.

Run `python tests/run_continues.py` after a local package build. The input fixtures check upright and cocktail control routing, cancellation and BCD credit debits. The gameplay fixture uses the packaged game, a later-loop player save, last-life and score seeds and coinage/free-play settings. It drives the cabinet inputs in MAME and writes the trace, snapshots and result under `src/gyruss-nova/build/continues/`. The input tests seed a stale planet on every combat board for P1 and both P2 control layouts. The chance-stage replay starts the ray, queues more ray commands, checks the sound CPU during the countdown and forces a stale Meptune phase before accepting on board 15. It checks the ship renderer for both special groups on board 16. Separate ending and turn-restart scenarios cover the final Earth bypass and the next credit. These checks do not establish physical-board timing or release readiness.
