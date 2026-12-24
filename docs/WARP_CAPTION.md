# Nova destination captions

The three countdowns read `3 WARPS TO THE SATURN`, `2 WARPS TO THE SATURN`
and `1 WARP TO THE SATURN` for Saturn. The approach reads
`GO TO THE SATURN`. All six planets use these patterns. Neptune and Jupiter
fill all 22 countdown cells and 17 approach cells. The final destination
is **EARF** in both places. Its shared record at 1662 uses the native F
glyph 93 and three trailing blanks to keep the seven-cell name width.

The approach label stays up until the ship arrives. The old 75-frame
countdown expired about halfway through the flight. At 0B9A the final
FAST_TRAVEL tick now queues erase 0320 and enters 0C70 to queue CHANCE STAGE
0114 in the same update. Only the banner uses the 120-frame timer. The
three regular warp announcements still clear before combat.

Text IDs 20..25 and 26..2B share six name records. The decoder at 134E
returns the destination, color and glyphs for both draw (07E4) and erase
(381C). It supplies a ten-cell or four-cell prefix length only for those
IDs. The draw path at 318D selects the full prefix at 4AE9 or its suffix at
4AEF. Erasing uses the same length and the native name terminator. The
ordinary warp color cycle and the six approach colors remain intact.

Bonus result cleanup at 0D56 used to borrow the leading space in URANUS.
Its blank now lives at 0E67 after the object-clear return. Both address
byte sums equal 75 hex, preserving the integrity calculation at 4C6D.

Run `python tools/test_warp_caption.py` for all 24 draw/erase combinations,
including adjacent tiles, and an ordinary game through the first bonus
result. The gameplay observer checks literal Neptune glyphs throughout
travel independently of the text records. `python tools/test_chance_travel.py`
checks that the erase and banner commands coincide with the final motion tick.

## Earlier one-warp caption corruption


The three-warps cycle moved regular combat to total-stage phases0/1/2 and
chance stages to3. One display consumer still applied the old stage+1
calculation:25AC, which colors the22-tile caption row during the120-frame
wave announcement.

Its table at25CF has three4-byte rows. The old calculation sent the last
regular wave to phase3 and read25DB..25DE, which is the header/first glyph
of an unrelated text record:18/87/05/EE hex. Those are not valid color-only
attributes. In particular87 andEE set tile flips;EE also selects bank1.
Consequently correct glyph bytes can display as unrelated pictures, and
normal erase code83 can display a bank1 graphic instead of a blank. The
problem depends on the active flash mode, explaining why one scenario showed
readable text while another showed red garbled graphics and residue.

The pinned MAME driver docs/references/mame/gyruss.cpp:get_tile_info confirms
attribute bit20 selects the extra character-code bit and bitsC0 control flips.
The video-queue trace proves that the1-WARP command and native erase both ran;
the bad attributes made their visible result wrong. Earlier tests checked
queued text IDs and missed this downstream display-table read.

## Correction

25AF's ADD A,1 becomes LD B,C1. A now retains the raw phase before AND3.
This replacement has the same two-byte size,7 CPU cycles and byte sumC7.
B is dead: subsequent RST18/RST08 do not consume it, and25C8 sets B=22 before
writing the row. Thus the protected24C1..25C0 sum used by1581, full-program
sum, native algorithms/failure branches and frame budget all remain intact.
Only25AF and25B0 differ from the preceding source-built variation. No other
CPU bytes, sound, graphics, scoring, objects or physical capacity change.

## Regression

The failing pre-fix report is retained locally underbuild/caption-bug-baseline/.
It failed all768 expected palette cases because each regular phase was offset;
the last phase in particular accessed the unrelated text record.

`python tools/test_warp_caption.py` executes25AC for all256 total-stage
values, every regular phase and all four flash-mode indices:768 cases in each
source-built canonical/Nova package. The expected three-row data comes from
canonical source assembly, never original CPU ROM inputs.

Ordinary-input difficulty1/native255-lives games then inspect exact caption
glyphs and bank/flip flags while the text is visible and require all22 cells
to be genuine blanks after cleanup. They cover all three Nova opening waves,
canonical comparison, multiple clears, actual death, native round integrity,
NMI timing, music command delivery and the first no-fire chance stage. Review
before/after-cleanup screenshots as well. These checks do not prove physical
board safety or replace interactive play.
