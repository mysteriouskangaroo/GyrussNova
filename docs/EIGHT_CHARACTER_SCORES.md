# Eight-character scores

Player1, player2, HI-SCORE and all five best-player entries now support eight
characters. Numeric scores extend through99,999,999. Only the first character
then becomes A–Z; the remaining seven stay decimal. AfterZ9999999 a player's
score wraps to zero. High score and ranked records retain greater values.

| Actual points | Display |
| --- | --- |
| 99,999,999 | 99999999 |
| 100,000,000 | A0000000 |
| 110,000,000 | B0000000 |
| 359,999,999 | Z9999999 |
| 360,000,000 | zero again |

Stock leading-zero suppression remains, including its two-digit zero display.
HUD fields start at upright x0/80/160,y8, each eight cells wide. Ranked scores
occupy columns 5 through 12. The rank is in column 2. The stage reached or
ALL precedes the three initials in columns 21 through 23. The entry cursor
uses the same position. The table keeps the existing font and row colors.

## Storage and lifecycle

Each score has five bytes: three little-endian packed-BCD bytes for0..999999,
one binary millions digit0..9, then one binary ten-million digit0..35.
Comparing byte4 down to byte0 preserves numeric order.0685 retains the native
command4/table413D award amounts, propagates carry through the new digits, and
wraps top digit36 to0. High-score compare/copy includes all five bytes.

The [life counter](LIFE_COUNTER.md) checks each player's score at `1617`.
Nova supports no extra lives or one every 25,000, 50,000 or 75,000 points.
The saved milestone follows the player between turns and survives score wrap.
Life awards saturate at 255 and deaths cannot underflow zero.

| Work RAM | Owner |
| --- | --- |
| 9B30..34 | Player1 score |
| 9B35..39 | Player2 score |
| 9B40..67 | Five8-byte entries: five score bytes then three initial glyphs |
| 940B..0F | High score; existing three bytes extended into940E/0F |
| 9B3A..3E | One stage tag per ranked entry, 1 through 96 for the stage reached. Zero is a built-in row and 97 displays ALL. |
| 9B3F | Discarded sixth stage tag during backward insertion |

The [three-trip ending](FOUR_TRIPS.md) uses the former gap at 9B3A..3F. These are existing physical work-RAM addresses,
outside the bounded warning allocation9B00..2F and below movement tables
9C00..9DFF. Canonical absolute references and Nova's bounded computed consumers
were reviewed: the native work clear covers these bytes, object/output loops
use their existing9000/9800 pools, stage saves stop before this range, and
cold/normal stacks do not enter it.940E/0F have no separate native consumers.
Startup clears the added high bytes; native20BE still initializes the original
high-score digits.5F73 calls14C4 to clear both complete player scores on a new
game, preserving high score/ranked entries. Deaths/turn saves do not clear them.

1428 loads the same default scores/initials from re-encoded40-byte template
4AF4.15A0 searches/shifts full score+initials records and sets9411 to the first
initial and9413 to its native video cell. Old9488..94AF and9663..9668 score
locations are retired. Fixtures detect this format and still support preserved
source-built six-digit controls.

## Chip allocation and integrity

Only main chips1 and3 change. Code fits the existing scoring, row-rendering and
insertion spans; retired ordinal-suffix table14CC..14DA supplies the new-game
helper. No object pool, clock, sprite/chip capacity or physical mapping grows.
Credit-byte renderer077F..079D and glyph tables3362/4DDC remain native.

Preserve instruction bytes borrowed as constants:0688=3A,06D4=05,06D7=07 and
06D9=03.4BC0's borrowed08 moves from15B4 to explicit unreachable constant1601.
Widening P2 erase changes070F's count6 to8;4CF0 formerly borrowed that count
for a six-row instruction panel, so it now loads literal6 at unchanged addresses.

Generated source bytes balance three checks in order:06DC keeps XOR0500..06FF
=2D; existing155C keeps overlapping resume sum1556..15D5=6C;1616 keeps sum
1550..164F equal to unchanged2E37. Existing5FB0 then retains the full-program
sum. Two passes reassemble so source/listing/chips agree. Original algorithms
and conditional failure branches remain intact.

## Validation

tools/test_score_width.py executes 8,871 packaged Z80 cases with 164,876 checks covering
both players, all native awards, numeric/letter carries, final wrap, high-score
order, HUD/ranked-row rendering and insertion, new-game reset and all four
extra-life settings. --quick omits the award matrix and must not
substitute for the full deployment run.

tools/test_score_width_gameplay.py runs real two-player input with one declared
score-RAM seed and one native0400 redraw packet. Native scoring, deaths and
turns then run normally, checked against an independent score model, with
screenshots/reset/NMI checks. It changes no ROM, PC, clock or death state and
supplies no shipping dependency. Other reports cover awards, regular/chance
play, both48-type tours, survival collisions/arrival, READY and cold title/video.
EIGHT_CHARACTER_SCORES_VALIDATION.json binds them to tested/deployed payloads.

These are source-build and stated emulator checks, not physical-PCB timing or
EPROM-installation certification. Original-board review remains necessary.

## Attract return dependency

The subsequent [attract/reset fix](COLLISION_AND_ATTRACT_FIXES.md) restores
4CF0's original `LD A,(070F)` and protects borrowed070F=06. Its replacement
`LD A,6` plus NOP displayed the same six-row instruction panel but changed
the4C09..4D08 sum used by4404 to select the next attract state. That caused
resets after demo completion and after initials returned to attract. Builds
now require that state-derived sum to beFE. Scoring storage and values are
unchanged by this correction.
