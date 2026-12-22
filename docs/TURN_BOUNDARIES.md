# Turn boundaries and hyperspace

## Formation state

The live player uses 9600..961F. P1 and P2 save 32 bytes each at 9620 and
9640. The entry queue at 9B00..9B2F is shared. A pending group without visible
warning cells can outlive the normal warning cleanup. At 0320 the queued flag
then suppresses preparation of the first group.

On death, 0922 restores any owned warning tiles via 56EF before clearing
the 48 bytes, including the queued pointer and catalog ID. The player's
own stage and progression are saved before selecting the next turn. The
last-life branch keeps the outgoing player selected for game over and
initials. A surviving player resumes from their own save at 1FD9.

A cleared queue still left the previous loop's random selector in 9EAD.
In the failing restart, the caption requested a group at 9719 in state 5.
State 6 loaded the new parameters at 4194 only after the group had been
selected. The correct stage number at launch therefore did not guarantee
the correct route.

The turn restore now calls CAP_LOAD_PROFILE at 1FEA, immediately after
copying the incoming 32 bytes. The caption reads that player's policy
from the workbook. State 6 retains the usual profile check, which can
reuse the cached row. No per-frame or per-group check was added.

Final exit and new game share 5F66. Both callers supply zero in A and B.
The helper clears 9600..965F and the selector 9662, leaving 9660/61 alone.
The high score and leaderboard survive. Current scores remain available for
game-over display and initials until 14C4 starts a new game. New game
also resets the entry queue, including any attract-mode choice. Object
cleanup at 0E43 invalidates the cached tuning row at 9E30.

The extra clearing initially put the first start frame over budget. The
actor clear now uses the existing LDI block at 20F3 for the same 927
copies after zeroing 9010. This keeps the full clear in a single update.

## Display and audio

Game over calls 54FD immediately, including games that skip initials.
42DC clears the two HUD rows with tile 00 and resets the four ship color
cells at 837E/F and 839E/F. Tile 83 is blank in bank 0 only. The initials
screen can now reuse it safely.

The former 5DD4 sound command read an operand at 23C5 in the parked loop.
That byte changed when the loop was optimized. The command now reads the
guarded 24 at 09F9. Ordinary travel sends 24, FF, 05 to the sound latch.
The pre-Chance transition at 5152 queues 00 before travel effect 15.
The later planet approach music and start/resume selections stay intact.

## Reproduction

The [observed results](TURN_BOUNDARIES_RESULTS.json) identify the tested package.
Build both source trees locally with packaging. Run these checks from the
project root using the complete source-built archives.

* `python tests/run_turn_restart.py` uses coin and start inputs and a
  second game without a reset. It seeds a loop-two save before the first
  turn loads, so the game selects that loop's actual policy. It sets one
  life at the natural death debit. Single-player and two-player runs cover
  a new credit and both handoff directions. The two-player runs also seed
  pending groups at death and restart. The test observes the policy and
  random branch at selection and the actual route pointer at 976A.
  With the current workbook, every fresh Neptune opening selects catalog 0
  and releases route 5212.
* `python tools/test_lives.py` exercises both handoff directions, every
  life count, separate saves and score retention, plus HUD write bounds.
* `python tools/test_lives_gameplay.py` checks the five-death game,
  immediate erase and initials. A score seed qualifies for initials.
* `python tools/test_wave_music.py` checks start/resume selection and
  observes the ordered travel commands at C100. Listening and physical
  board timing are outside this test.
