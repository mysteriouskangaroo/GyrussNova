# One-warp caption corruption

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
