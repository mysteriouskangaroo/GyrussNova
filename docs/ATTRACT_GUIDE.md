# Illustrated attract guide

![Ships and formation indicators in MAME](attract-guide.png)
![Chain and ending bonuses in MAME](attract-bonuses.png)

Two pages follow the attract high scores. Each new line and its illustration
appear together at 30-frame intervals. Each complete page stays up for 909
frames (15 seconds) before the next page or the demo. A credit or free-play
Start skips the guide during a reveal, a hold or the transition. Entering initials and switching players keep their usual flow.

## Reading the pictures

* Blue and orange ships pay 100 points in flight or 50 while parked. The
  second row follows the same shielded ship from bright green to shaded
  green to its normal color. Three hits in flight earn 300 points.
* The gold symbols illustrate the path. Aim at the arrow for the entry
  position. Its bend shows which way the ships turn. See the
  [animated formations](formation-indicators.html) for individual routes.
* Clearing an entire entering formation earns 1,000 points. Each subsequent
  clear adds 500 up to 5,000. Losing a ship resets this regular chain.
  [Chance-stage progression](PROGRESSIVE_FORMATION_BONUS.md) is separate.
* Finish all three trips to earn 25,000 points per spare ship plus a
  [bonus for time saved](PROGRESSION_TUNING.md#time-played-and-ending-bonus).
  The ship marks the reserve award. The clock marks the points earned for
  each full tenth of a second under the target. The guide reads both time
  settings from the same workbook cells as the payout. At a rate of zero
  it shows TIME BONUS OFF and omits the clock.

## Implementation and tests

Attract state 5 calls the page loader at `3C7B` with request `F1`. The sub CPU
copies `EE90..EFFF` into the idle motion page and two sprite tails using
the same transfer as the ending clock. State 5 retains the copyright check
at `00F9`. State 6 uses the native row clear and tile writer, five paired
ship views at `9810`, and the normal attract star update. Request `F2` replaces
only the motion page with the bonus instructions from `EC20..ED1F`. The two
sprite tails keep their handlers throughout. On exit the guide
clears the views and requests resident motion page 3 from fixed ROM.
The demo path runs the original checks at `4104` before state 7.

The [compiler](../tools/bonus_wins.py) stores each line as color, tile
address, glyphs and a terminator. The [renderer](../src/gyruss-nova/asm/ending/guide.asm)
groups bank 1 illustrations with the following bank 0 label. Two unused
tiles in the indicator allocation (97 and 9B) form the left side of the
clock. Bit 7 mirrors them for the right side on the rotated display.
Headings start at column 2. Picture labels start at column 10 on the first
page and column 6 on the second.

Run `python tools/test_attract_guide.py` against the project ZIP. It checks
two visits separated by a demo, text and art positions, the hold, moving
stars, interruptions and motion page restoration. Logs, screenshots and
archive-bound results are under `src/gyruss-nova/build/attract-guide/`.
Use `python tools/test_bonus_wins.py` for the packed records and
`python tests/run_ending.py` and `python tests/run_continues.py` for
the other users of the shared memory.
