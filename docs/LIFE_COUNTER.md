# Life counter and numeric HUD

The life display is one native ship plus a yellow decimal count, without
leading zeroes. It counts **spare ships only**:0 is shown while playing the
last ship. The internal total still includes the current ship and saturates
at255, so the largest displayed spare count is254. An extra life at the cap
does nothing, with no award sound or redraw request. Losing a life decrements
the internal total; a repeated debit at zero leaves it zero.

The previous display stopped at five ship icons even if the actual counter
was higher. Its unsigned byte also wrapped from 255 to zero on an extra-life
award, and a death at zero wrapped back to 255. Both wraps were reproduced in
the saved, source-built pre-change package. This establishes possible causes,
not which happened in the reported session. The native 255-life cheat DIP
also remains selectable; it is a finite count, now displayed accurately.

## Choosing extra lives

Launch with `./tools/Start-Mame.ps1` and open **Tab ? Plugin Options ?
Gyruss Nova ? Extra lives**. Use Left or Right, then select **Reset to apply
(ends game)** or restart MAME. The menu also works with `-NoDeveloperControls`.
MAME saves the DIP settings in the launcher's own configuration directory.
The coin/start screen shows the active rule. Starting lives remain independent.

The stock Gyruss driver has two fixed labels for Bonus Life. Its third
switch bank groups switches 2 through 8 as **Unused**. The project menu
sets those existing fields. With the archive alone, use this mapping in
**Tab ? DIP Switches**, then reset. Off means the switch is open.

| Nova setting | SW2:4 | SW3:2 | Stock Bonus Life label | Stock Unused |
| --- | --- | --- | --- | --- |
| No extra lives | Off | On | 30k 90k 60k+ | On |
| Every 25K (default) | Off | Off | 30k 90k 60k+ | Off |
| Every 50K | On | On | 40k 110k 70k+ | On |
| Every 75K | On | Off | 40k 110k 70k+ | Off |

At startup, `59BD` calls `4BF3` with the complemented SW2:4 bit. The
helper combines it with bit 1 of the raw SW3 port at `C100`. Nova uses
only SW3:2 for this setting and leaves demo music on SW3:1. The physical
switch mapping follows the driver and has only been tested in MAME.

## Storage and native behavior

| Address | Meaning |
| ------- | ------- |
| `9600` | Active player's unsigned total lives, including current ship |
| `9620` / `9640` | Player 1 / player 2 saved life byte, in native turn-state blocks |
| `9443` | Reset-time extra-life mode 0 through 3 |
| `9604` | Last paid milestone in thousands modulo 100, packed BCD |
| `9624` / `9644` | Milestone in each player's saved turn |
| `1653..1656` | BCD intervals 00, 25, 50, 75 |
| `1617..164B` | Extra-life check and saturating award |
| `164C..1652` | Zero-safe death debit, called from `091F` |
| `42DC` | Bounded HUD erase-only entry |
| `42EE..4337` | Command 6 draw entry, replacing old renderer and private position table |
| `54AC` | Return max(total lives minus one, zero) |
| `531D` | Leading-digit writer, advancing only after a visible digit |
| `54FD` | Initials setup: original object cleanup followed by HUD erase |

The check at `1617` reads the current player's thousands and tens-of-thousands
digits. Decimal subtraction from the saved milestone gives progress modulo
100,000 points. The largest interval is 75,000. A single 30,000-point
perfect award at 74,000 would appear as just 4,000 progress. To keep each
step within range, the results screen pays 10,000 per refresh for one,
two or three refreshes. The normal life check runs each refresh. This
also preserves both crossings when 24,000 grows to 54,000 at the 25,000
setting.

Crossing a milestone advances the saved value by one interval, preserving
overshoot. The interval divides the 360,000,000-point score range evenly
for every setting. At 255 lives the milestone is still consumed. It cannot
award again after a death. Turns save progress independently, and a new
game clears both players. A zero interval skips the entire award path.

The ship uses four private copies of its original artwork at `877E/F` and
`879E/F`, with native palette `02`. Bank1 codes `EE/F2/F3/F4` come from four
unassigned cells in the existing reserved title allocation. The source graphics
compiler shifts the copied artwork down4 pixels inside its existing16-pixel
box; the original bank0 artwork stays unchanged. Left-aligned digit cells at
`875F`, `873F`, `871F` occupy
upright x24/32/40, y248. The digits sit immediately to the right of the ship
and align with its visible center. Screenshot pixel bounds are ship247..255
and digit248..254: both centers are y251. Moving only the digit by a whole
tile would leave a four-pixel center offset.
Color `11` is the native yellow score palette, with
the foreground priority bit. Stock numeric glyphs and the existing digit
writer are reused. Four reserved glyphs are repurposed, with no extra work RAM,
sprite records, draw operations or chip capacity. Inactive/attract drawing clears the life area.
Normal updates clear columns 0 through 6. The TRIPS field in columns 8
through 16 stays visible during life changes. The erase-only entry clears
columns 0 through 17, including both fields, and leaves CREDIT alone.

Actual initials setup at `4C57` calls `54FD`, replaying the displaced native
`0E43` cleanup and then erasing the HUD. The call target preserves the native
`4C09..4D08=FE` sum: `43+0E` equals `FD+54` modulo256. This is needed because
that sum selects attract state after initials, as well as serving integrity
checks. The command6 pointer change has its own generated compensation at
`1B81`; native checksum algorithms and failure paths remain enabled.

The reclaimed renderer contains a native integrity-failure destination:
`06EE`'s unchanged `JP NZ,42FE`. Normal HUD drawing jumps over `42FE`, which
now explicitly executes `RST 00` to the native reset path. A bad checksum
must never become a harmless HUD return. The native checksum arithmetic,
conditional branch and destination remain in place; generated source bytes
preserve all build-time integrity constraints.

## Validation

`python tests/run_bonus_dips.py` exercises all four plugin choices, soft
resets and fresh MAME launches with the saved configuration. It verifies
the menu callbacks, reset-time values, adjacent settings and printed rules.
It does not drive the Tab menu by keyboard.

`tools/test_lives.py` executes 6,288 packaged Z80 cases with 609,301 checks.
The separate [Mars transition test](MARS_LIVES_FIX.md) checks the last ship
through Mars, its results and Earth on loops 1 and 2.

- Every count 0..255, both players, all four settings, repeated milestones,
  nonmatching scores and inactive-game suppression.
- Every death count, both players, with and without another player's turn;
  saved counts, score isolation, power-up reset and the game-over branch.
- All256 internal counts, their spare-count rendering, every video/color
  cell, leading blanks, yellow digits, native ship and inactive/initials clearing.
- A continuous 255-death drain ending at zero and game over.
- Native integrity success and a test-only corrupted checksum read, requiring
  the real failure branch to reach `42FE` and reset. Shipping ROM is unchanged.

The optional local pre-change package additionally reproduces both wraps.
`tools/test_lives_gameplay.py` uses real coin/start input and the ordinary
five-life DIP. One declared12340 score-RAM seed qualifies for initials without
crossing an extra-life threshold; there are no forced deaths, PC/ROM writes
or clock changes. Five natural deaths reach game over; the yellow HUD shows
4,3,2,1,0 spares and clears at initials, with zero resets. Screenshots were
reviewed for the adjacent number and clean initials screen. The score-width
quick regression passes361 additional cases; three structural tests check
the guard and its mutation failures. A separate6500-frame initials test
confirms all three letters and returns to attract without a reset.

[LIFE_COUNTER_RESULTS.json](LIFE_COUNTER_RESULTS.json) binds the earlier HUD observations
to the exact source-built package. Routine package checks were skipped as
requested. These targeted tests do not establish physical-board timing; the
existing 13-mover/10-bullet deployment block remains. The installed MAME
archive was not overwritten.

The later pixel-alignment and asteroid-shot changes are bound to their rebuilt
package in [HUD_ALIGNMENT_AND_ASTEROIDS_RESULTS.json](HUD_ALIGNMENT_AND_ASTEROIDS_RESULTS.json).

See [turn boundaries and hyperspace](TURN_BOUNDARIES.md) for the current
reset, HUD erase and sound-command behavior.
