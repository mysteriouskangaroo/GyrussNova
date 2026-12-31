# Three trips to Earth

## Gameplay and state

The TRIP field sits between the spare ships and CREDIT on the last row.
It reads the active player's zero-based board at `9609` and displays
`1 + floor(board / 24)`. The game starts at TRIP 1/3 and advances to
2/3 and 3/3 on stages 25 and 49. Each Earth bonus stays on the
current trip. Stage 72 leads directly to the ending after its results.
Lives and turns need no separate trip counter.

The normal results state 18 still awards points, applies the player's
extra-life setting and holds for 255 updates. At `0D6B`, after removing
the score text, `END_CHECK` takes live board index 71 to state 19.
Earlier boards keep the usual `0DBA` advance. The endpoint uses the
existing Earth picture at `4CEA` and the opening cue at `5DB6`.
State 19 continues the results star animation at `3831` once per update
through the payout and final score. The Earth sprites occupy `9818..985F`,
below the idle slots the star routine can use. No sound data changes.

The screen reads

> YOUR EVERY EARF
> TRIP ARE COMPLETE!
> CONGRATULATION!
> WE WISH YOU
> ALL THE BEST!

The ending draws the HUD ship and its reserve count before tallying.
The calculation stays visible beside them, including the zero-reserve case.
The tally consumes one spare per refresh using the existing five-byte
player and high-score addition at `069A`. The last ship pays nothing.
There is no extra-life check during the tally. The bonus display uses
`9300..9304` only after the last combat and results state, when player
shots have been cleared. The units byte of the reserve bonus stays zero.
The largest legal reserve payment is 6,350,000 points for 254 spares. The normal score wrap still
applies. After the tally, the timer advances every fourth frame. The equation
stays up for 180 timer ticks (about 12 seconds). The final score appears
below it after 30 ticks and stays visible for the remaining 150 ticks.

The outgoing player receives a completion marker of 72 in the live
stage byte and zero lives in their own save at `9620` or `9640`.
There is no launch of stage 73. The normal qualification code at `427A`
runs before initials. Players below fifth place see the list without an
initials prompt. The other player keeps their save and score.

## Active time

The live path at `9EB7` runs once on each playable combat and chance
update. Death bypasses it. Travel, READY, scoring, continues and the ending
use separate updates. The counter at `9606..9608` is part of each turn save.
It stores a remainder of 0 to 59 frames followed by a 16-bit count of groups
of 60. The regular attack trigger retains its own 60-update divider at
`9F18` or `9F19`, including death updates. Continuing preserves elapsed
time even though the score starts fresh.

Sixty refreshes take 99 hundredths. The report rounds the remainder
once using `floor((33 * frames + 10) / 20)`. It displays the elapsed time
beside the score on the continue offer. Only state 19 pays for time saved,
once when drawing the ending panel. It subtracts the displayed time from
the target, discards any partial tenth of a second left over and pays the
configured rate for each full tenth saved. The target and rate come from the
[Time bonus tab](PROGRESSION_TUNING.md#time-played-and-ending-bonus).
The temporary clock and time award use retired launch storage at
`97D0..97DE`. The report uses the same score addition as the ship payout.

The sub CPU handles request `F0` by copying the report from `ED20..EE8F`
to the idle motion page `A600..A6FF` and sprite tails `A1C8..A1FF` and
`A3C8..A3FF`. The offer waits for acknowledgement. The ending completes
its row clear before reading the page. Fixed code restores motion page 3
after the report returns. A later coin refresh leaves the report alone.

## Storage and artwork

The green SCORE, STAGE and NAME headings occupy row 15. The initials
prompt sits above them on row 13. Ranks run down rows 17 to 25, with
the copyright line below on row 29 during initials entry. The attract
sequence still checks the copyright on its original row. The native initials cursor starts
at column 21, the same column the table renderer uses.

The five stage tags at `9B3A..9B3E` occupy the documented gap after both
player scores. Cold boot clears them. New-credit clearing stops at `9B39`.
A qualifying insertion shifts the tags backward with the same rank index
as the score records, dropping the old fifth tag into `9B3F`. A tag of zero
means no play history. Values 1 through 72 display the stage reached,
including an unfinished stage. Only the ending advances the tag to 73,
which displays ALL after the third Earth bonus.

The fixed ending code fits the three main Z80 chips. It shares space with compact
pose tables in `gyrussk.2`. Each of 256 poses on page `3F` stores two flip
bits and a six-bit glyph or pair index. Radius selects the band and base.
The small bands at offsets 40 and 60 retain identical-heading folding.
The parked triples at `3D31` remain unchanged. The attract-mode constant
at `3C90` stays 04. The slash and equals sign use bank 1 tiles F5 and F6 in the reserved
title pool of `gyrussk.4`. The clock uses F8 and F9 in the same bank. The build checks for overlap with the title and
ship and retains bank 0. No new chip, memory, sprite slot or clock is needed.

## Local verification

Run `python tests/run_ending.py` against the complete local build. The
fixtures use the developer jump to reach Earth and let the full bonus run.
They seed reserve counts and a perfect hit count for the perfect scenario.
They compare the live frame count with the saved clock before seeding long
runs and checking the displayed time and points around the cutoff.
They check all three visits, P1 and P2 finishes, the extra life earned during
perfect results, zero and maximum spares, score display, ALL, no-qualifier
display and player handoff. During the ending they also check that the
eight dedicated star positions keep moving while the Earth sprite records
stay fixed. The sound-latch test observes command 25 hex.
It does not evaluate listening quality. Screenshots and results are under
`src/gyruss-nova/build/ending/`. The pose fixture runs both rendering
paths for 2,304 combinations against the canonical source assembly.

`python tools/test_score_width.py --quick` also checks stage-tag insertion,
numeric stage glyphs, initials positions and leaderboard retention on a new
credit. `python tests/run_turn_restart.py` covers ordinary losses and restarts.
`python tools/test_input_latency.py` covers the focused one-frame input cases.

The stage 49 difficulty 8 stress run on the first ending build recorded
one 16.524 ms main update over the 16.500 ms budget in 16,460 frames.
The video observer flagged 15 incomplete ship updates and matched 820 of
822 early launches before the next interrupt. No resets or nested interrupts
were observed. These samples do not establish whether the ending work
affected combat timing. Hardware release remains blocked.
