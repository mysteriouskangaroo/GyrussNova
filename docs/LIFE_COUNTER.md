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

## Storage and native behavior

| Address | Meaning |
| ------- | ------- |
| `9600` | Active player's unsigned total lives, including current ship |
| `9620` / `9640` | Player 1 / player 2 saved life byte, in native turn-state blocks |
| `9604` bit 0 | Native extra-life threshold latch, saved with the player |
| `1617..164B` | Extra-life check and saturating award |
| `164C..1652` | Zero-safe death debit, called from `091F` |
| `42DC` | Bounded HUD erase-only entry |
| `42EE..4337` | Command 6 draw entry, replacing old renderer and private position table |
| `54AC` | Return max(total lives minus one, zero) |
| `531D` | Leading-digit writer, advancing only after a visible digit |
| `54FD` | Initials setup: original object cleanup followed by HUD erase |

The existing extra-life tables at `1653` and `4BF3`, DIP selection, selected
player score lookup and threshold latch are retained. They still check the
relocated score's native low six digits, repeating through higher millions.
At the cap the threshold latch is consumed normally, so the same threshold
cannot award again after a subsequent death. A new eligible threshold can.
Other latch bits, score awards, turn saves, player switching, power-up reset
and game-over behavior remain native.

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
The bounded twelve-column erase remains inside the mapped video RAM.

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

The later Mars transition fix adds 512 actual-Z80 cases covering all256 life
counts and both players through native `4CCA`. The life suite now passes
4,163 cases and 578,974 checks. A separate full-transition fixture reproduces
0-to-24 spares in the preserved faulty package and requires0-to-0 through
Mars, its results and Earth on loops1/2 in the corrected package. See
[MARS_LIVES_FIX.md](MARS_LIVES_FIX.md) and its bound results for current evidence;
the original validation counts below describe the earlier life-HUD work.

`tools/test_lives.py` executes 3,651 packaged-Z80 cases with 577,438 checks:

- Every count 0..255, both players, both extra-life DIP tables, set/clear
  threshold latches, nonmatching scores and inactive-game suppression.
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

[LIFE_COUNTER_RESULTS.json](LIFE_COUNTER_RESULTS.json) binds these observations
to the exact source-built package. Routine package checks were skipped as
requested. These targeted tests do not establish physical-board timing; the
existing 13-mover/10-bullet deployment block remains. The installed MAME
archive was not overwritten.

The later pixel-alignment and asteroid-shot changes are bound to their rebuilt
package in [HUD_ALIGNMENT_AND_ASTEROIDS_RESULTS.json](HUD_ALIGNMENT_AND_ASTEROIDS_RESULTS.json).

See [turn boundaries and hyperspace](TURN_BOUNDARIES.md) for the current
reset, HUD erase and sound-command behavior.
