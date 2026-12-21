# Mars approach adding 24 lives

The reported loop1 sequence was reproduced exactly: the HUD showed0 spare
ships before Mars and24 on the following Earth three-warps stage. This was
a real life-counter change caused by a missed native integrity dependency.

The approach calls `4B68`, whose six-entry table at `4B70` selects Mars's
renderer `4CCA`. Before drawing its tiles, that routine computes the eight-bit
value `C0 + sum(06E0..07DF)` and adds it to total lives at `9600`. Native sum40
makes the addition zero. The faulty source-built image instead summed to58,
adding18 hex, or24 decimal. One current ship became25 total. The renderer
does not request a HUD refresh, so the display continued showing0 until the
next regular stage drew24 spares. The bonus itself did not award these lives.

The canonical Ghidra seed now follows all six planet handlers; shared
annotations explain the local instructions and caller. Canonical assembly
reconstructs the native renderer with labels and comments, preserving its
instructions. The variation keeps that entire routine and its constants.

The correction preserves the input sum instead of altering the calculation.
Score letters still read the same native aliases: `4DDC+(A-10)` becomes
`(4DDC-10)+A`, removing a two-byte subtraction. The existing terminal `JP0796`
makes the resulting two bytes at `07DB..07DC` unreachable. The source build
generates compensation at07DB, reassembles, and checks both sum40 and the
unchanged Mars loop/store. Public digit entries07BC/07BD and chance-star
entry07DD remain fixed. No new RAM, ROM chips, extra-life rules, thresholds,
awards or per-wave life adjustments are introduced.

Validation uses complete source-built archives and never original CPU ROMs:

- The preserved faulty package reproduces one total life becoming25 at
  PC4CDD during Mars approach, then24 spares on Earth.
- The corrected package preserves one total life and0 spares through natural
  Mars bonus completion, results and Earth entry on loops1/2 (boards20/44).
  This fixture declares one last-life RAM seed before the opening native HUD
  draw and uses the existing developer stage selector. It forces no kills,
  deaths, life stores, ROM instructions or CPU clocks.
- All256 counts and both players preserve their active and saved life values
  through actual Mars code. The extended life suite passes4,163 cases and
  578,974 checks, including thresholds, saturation, debits, turns, HUD bounds
  and the existing native integrity-failure reset test.
- Score-width rendering/insertion/threshold fixtures pass541 cases and9,156
  checks, with all36 leading score codes included. Normal five-life play
  reaches five natural deaths, game over and initials without a reset.
- Build validation passes exact chip sizes, native integrity and archive
  member checks. The21 build tests include independent rejection of a wrong
  Mars input sum even with the whole-program sum balanced, and a changed
  native Mars routine. Three life structural tests also pass.

[MARS_LIVES_RESULTS.json](MARS_LIVES_RESULTS.json) binds the evidence to its
source and archive. Raw before/after archives, state traces and reports remain
under the ignored `src/gyruss-nova/build/mars-lives-diagnosis/` and
`mars-lives-gameplay/` directories. Routine MAME package smoke was skipped as
requested; these are targeted MAME tests. The existing timing/deployment
block remains and the installed MAME archive was not replaced. These tests
do not establish physical-board timing or safety.

## Check of the other planets

`tools/test_planet_lives.py` calls the real six-way `4B68` dispatcher and
shared drawing helpers for Neptune, Uranus, Saturn, Jupiter, Mars and Earth.
Each package passes7,072 cases and36,528 checks: all256 life counts, both
players and both screen orientations on loop1, then counts0/1/254/255 on
later loops through the native eight-bit stage boundary. Saved player-life
bytes are checked independently, and a write observer requires the only
active-life store to be Mars's native4CDA instruction.

The preserved faulty package changes lives only on Mars, always by24
modulo256; the other five planets preserve every tested count. The corrected
package preserves lives on all six. The static trace agrees: the other
handlers draw tile/sprite artwork through4E77/4D04 without Mars's life-sum
calculation. The Mars defect would recur on later visits, not just loop1.
This checks the planet-rendering paths; it is not a claim about every other
gameplay or integrity path in the program. The bound results include the
full before/after planet audit.
