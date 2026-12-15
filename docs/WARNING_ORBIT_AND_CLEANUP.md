# Orbit warnings and death cleanup

Outer warnings now sit near the ship's rotation circle. They preview the
actual point where each enemy path crosses that circle inward, rather than
its first visible point at the screen edge. Inner warnings keep their24px
outward crossing. Enemies still pass through the indicated point.

Top-edge cues have a minimum upright y of24px (tile row3), moving the
highest markers and their arrows down one8px tile from row2. The other
positions retain their projection. This uses the sprite's existing footprint,
without changing the crossing gate, entrance bins, arrow bearing or timing.
The independent7px overlap proof includes this clamp and both sprite centerings.

| Cue | Prediction gate | Display radius |
| --- | --- | --- |
| Outer | Native radius parameter40..44 on approach | 111px, native ship collision orbit28hex |
| Inner | First outward parameter<=168 | 24px |

The foreground predictor follows the same native movement as the live actor.
It uses the angle at the selected crossing, rather than pulling an old edge
marker inward along an assumed straight line. The arrow describes the following
16 native movement frames. Several paths turn before reaching the new outer
crossing, so their arrow profiles were recalibrated. The tiny emanation is
centered inside the sprite footprint; it must overlap the actual crossing by
itself, including the two sprite-centering modes and retained fractions.

The existing four discrete entrance bins remain, with the Earth regular21/23
pair adjusted to0/64/128/192 for the tighter footprint proof. Counts, waits,
movement, firing, scoring, sounds and later enemy AI retain their rules.
The separate `direction_reference_clockwise` field preserves the formation's
initial direction policy when an arrow moves farther along a turning path.
The2-warps counterclockwise rule is unchanged. Warning timing still adds no
launch delay.

## Residue fix

Two cases could leave old artwork behind. Some reset paths cleared the saved
warning count before erasing its tiles. Separately, cleanup skipped a remaining
warning glyph if a native color-only write had changed its21/2F palette/bank.
The old source-built package reproduces both cases in declared RAM fixtures.

Runtime reset now erases before clearing ownership and pending forecasts. If
our warning glyph still occupies a cell, cleanup restores the saved tile. It
also restores our old color while21/2F is still present; a newer native color
survives. A changed native glyph survives cleanup. Death therefore clears the
indicators on its first NMI update, before the native READY/respawn sequence.

Cold initialization is separate:57DC calls0471 before301B initializes9Bxx RAM.
It keeps the raw flag clear and never reads uninitialized tile records. The
normal NMI path drains the native sound FIFO exactly once without an extra
CALL/RET. A wrapper runs only for cancellation; direct reset callers
only erase/reset and do not drain sound.

## Source and storage

`warnings/radius.asm` now owns the gate at56D0..56DD and NMI/reset/erase code
at56DE..56F9, replacing the previously copied45-byte radius table in that
already-retired formation slot. The projection uses the native111px ship orbit
from source-built Konami tableE000[40].53D0 shifts either emanation into its
predicted sprite footprint. Runtime cancellation uses56E7; cold0471 uses raw048F.
The same48 mapped warning bytes, chips, graphics codes and object pools remain.
No sound, graphics, PROM or Konami-1 images change.

## Validation

The later gold-bar report exposed a third case: native READY eraser381C..3830
changes only tile bytes. It can overwrite a live warning with83 while leaving
the warning's21/2F graphics bank/color. Bank1's83 contains visible gold artwork.
The old cleanup skipped that cell because its glyph had changed, permanently
leaving the bar after READY disappeared. The updated loop releases its own
color independently of glyph ownership, on live ticks as well as cancellation.
It preserves changed native glyphs and later native colors.

`tools/test_warning_ready_overwrite.py` reproduces the bar on the prior
source-built installed package, then requires clean NMI tails on the candidate
through real-input boot and native deaths/READY. No RAM or ROM injection is
used. The cleanup suite now includes124 physical-Z80 fixtures, including eight
live-overwrite cases. Native launch timing and the48-byte allocation stay exact.

One initial fixed candidate exceeded the NMI deadline during a dense firing
tour and was rejected. The equivalent speed-limit loop now predecrements170
before subtracting3: it yields the same169-floor(low/3) threshold, with less
loop work and unchanged sampler/target addresses. It does not alter bullet
speed limits, native velocity data, firing rules or chip capacities. See the
source-bound `GOLD_BAR_FIX_VALIDATION.json` for the final observed results.

The focused cleanup test executes124 physical-Z80 cases: two/four-cell cues,
invalid player/mode states, a ready-but-cancelled forecast, changed native
colors and glyphs, raw cold initialization and exact sound-drain counts.
Two gameplay scenarios seed9000=F0 only while a cue is visible; one additionally
seeds a color-only takeover. Native death animation, READY and respawn then run
normally. Both must erase on the first NMI and reach a clean captured READY
screen. These seeded cases complement ordinary real-input death observations.

The geometry proof checks all65536 retained fraction pairs, both native chance
clock phases, both directions, all four bins, paired sources and both sprite
centering modes. It requires the individual7px emanation to overlap and the
arrow error to stay within30 degrees. Physical predictor fixtures and the
ordinary/gated/full-fire48-type gameplay tours provide separate evidence.
All native integrity checks and the16.5000165ms NMI deadline remain enforced.
See [recorded validation](WARNING_ORBIT_AND_CLEANUP_VALIDATION.json). Emulator
observations do not establish exhaustive physical-board timing or suitability
to burn and install.


An initial candidate used a wrapper on every NMI, adding about9 microseconds
to otherwise idle warning frames. The full-fire tour caught one nested entry
just before native RET01A8 on a busy Uranus board. That candidate was rejected.
The normal path now jumps straight to the native sound tail; cancellation alone
uses the cleanup wrapper. The sprite-copy timing and16.5000165ms deadline were
not relaxed. Another busy firing frame exposed a16.882ms overrun. The final
candidate also reduces equivalent shot-initialization arithmetic; see
[firing implementation](ENEMY_FIREPOWER.md). Independent complete-initializer
fixtures preserve the bullet fields and pointer conventions. The full-fire
tour also allows a destroyed outer leader to miss
its crossing without recording a fictional observation; the fire-gated tour
must separately observe all48 actual origins and outgoing arrows.
