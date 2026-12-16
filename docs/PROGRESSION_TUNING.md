# Progression tuning

The editable source is [progression.json](../src/gyruss-nova/asm/progression.json).
The normal build validates it and generates the small assembly table. Loop 1
uses stock bonus movement and launch spacing; later loops retain the
previous accelerated bonus settings. Regular movement and firepower still inherit
current Nova behavior.

A loop is all six planets: Neptune, Uranus, Saturn, Jupiter, Mars and Earth.
Each planet has three regular boards and one chance stage, giving 24 boards.
The table uses the overall board number, independently of the DIP difficulty.

### How to read the table

Every percentage uses **100% as its baseline**: `100` means unchanged,
`125` means 25% above baseline, and `75` means 25% below baseline.

- **Loop:** One trip through all six planets. Loop 2 is your second trip.
- **Boards:** The overall stage numbers covered by that row, counting regular
  waves and chance stages. Each complete loop contains 24 boards.
- **Entry %:** Formation movement speed relative to the native speed for that
  planet/route, including chance-stage formations. `100` is native, `125`
  means 25% faster, and `75` means 25% slower.
- **Enemy %:** Independent enemy movement speed relative to that stage's native
  speed. `100` preserves the existing difficulty progression; `125` means
  25% faster and `75` means 25% slower. Attack and firing delays are separate.
- **Fire %:** Opportunities to try shooting, relative to current Nova.
  `100` preserves Nova's existing firepower; `125` means 25% more opportunities
  and `75` means 25% fewer. Nova's baseline already has 25% more opportunities
  than original Gyruss. Cooldowns and the eight-bullet limit still apply, so
  this is not a guaranteed percentage change in bullets on screen. Bullet
  travel speed is separate. Chance-stage enemies never shoot.
- **Bonus %:** Chance-stage movement clock relative to stock. `100` is stock,
  `150` means 50% faster, and `75` means 25% slower. This multiplies the entry
  speed: Entry `100` and Bonus `100` give stock bonus movement. It does not
  change regular-wave movement.
- **Spacing %:** Wait between chance-stage launches relative to stock.
  `100` is the stock wait, `125` means 25% longer waits, and `75` means 25%
  shorter waits. Higher spacing spreads arrivals farther apart; lower spacing
  launches enemies more frequently. Regular-wave launch timing is separate.

**Example: Loop 2** keeps native regular movement and current Nova firepower
(`100` in Entry, Enemy and Fire), with chance-stage movement at `150` (50%
faster) and launch waits at `125` (25% longer).

All regular movement/fire columns currently stay at `100`, so this table adds
no extra loop-based ramp to them. Native enemy speed can still vary by stage.
Cabinet difficulty, bullet travel-speed variation, aiming spread and formation
direction are separate settings.

**Implementation note:** This file uses the requested common 100% scale.
Implementation/configuration changes are deferred; the current JSON still
uses native/absolute movement selectors and an increase-above-stock value for
bonus speed. Not every percentage illustrated here is supported by the
current code. This documentation change preserves all current game settings.

| Loop | Boards  | Entry % | Enemy % | Fire % | Bonus % | Spacing % |
| ---- | ------- | ------- | ------- | ------ | ------- | --------- |
| 1    | 1-24    | 100     | 100     | 100    | 125     | 100       |
| 2    | 25-48   | 125     | 125     | 110    | 150     | 125       |
| 3    | 49-72   | 150     | 125     | 120    | 175     | 125       |
| 4    | 73-96   | 150     | 150     | 130    | 175     | 125       |
| 5    | 97-120  | 100     | 100     | 100    | 150     | 125       |
| 6    | 121-144 | 100     | 100     | 100    | 150     | 125       |
| 7    | 145-168 | 100     | 100     | 100    | 150     | 125       |
| 8    | 169-192 | 100     | 100     | 100    | 150     | 125       |
| 9    | 193-216 | 100     | 100     | 100    | 150     | 125       |
| 10   | 217-240 | 100     | 100     | 100    | 150     | 125       |
| 11   | 241-256 | 100     | 100     | 100    | 150     | 125       |

This Markdown table is a readable reference. **Editing it alone does not change
the game.** Edit the matching fields in
[progression.json](../src/gyruss-nova/asm/progression.json), then rebuild.
Keep this table synchronized with those settings.

Loop 2's current JSON row is shown below for implementation reference.
`"native"` maps to Entry/Enemy `100` in the table; the existing bonus increase
of `50` maps to Bonus `150`. Fire and spacing already use the table's scale.

```json
{
  "loop": 2,
  "formation_vector": "native",
  "enemy_vector": "native",
  "enemy_fire_percent": 100,
  "bonus_speed_percent": 50,
  "bonus_launch_spacing_percent": 125
}
```

## Formation direction

Direction joins movement speed and firepower as a formation tuning option:
`clockwise`, `counterclockwise`, or `random`. The current rule applies on every
loop: random entrances with counterclockwise primary sweeps at2 warps, and
random entrances/directions at1 warp. Three-warps and chance stages retain
their previous random direction. See [Formation direction](FORMATION_DIRECTION.md)
for the wave table, paired-stream meaning and reusable authoring interface.
This policy is currently assembled separately from the per-loop JSON fields.

## Existing movement implementation

The table above now expresses movement relative to native speed. The runtime
still supports only native movement or the following absolute overrides; a
relative-percentage implementation is required before using Entry % or
Enemy % values other than `100`.

Both vector columns accept `"native"`, `"160"`, `"170"`, or `"180"`. These are
existing fixed-point vector magnitudes, **not percentages above today's speed**.
The actual magnitudes are approximately 159.77%, 169.92% and 179.69% of the
original 256-unit reference vector. Reusing them costs no new vector storage
and avoids per-actor multiplication. Other values fail the build.

`formation_vector` selects movement during entry routes, including chance
stages and the native secondary-entry paths. `enemy_vector` selects the
common autonomous movement at `4ECB` after entry. Some special actors also
use that common movement; this is not a separate speed control for every
asteroid, orb animation, turning rule or AI state timer.
Other native movements that use `4F16`, including departures, also follow
the formation vector setting.

The native first-wave formation magnitudes by planet are approximately
110, 120, 140, 110, 160 and 170. Each planet's reflected waves retain its
first-wave speed. Native autonomous movement uses difficulty index `960A`:

| Native index | Vector magnitude |
| --- | --- |
| 0–1 | 120 |
| 2 | 140 |
| 3 | 150 |
| 4–5 | 160 |
| 6–11 | 170 |
| 12–17 | 180 |

The native index increases on regular boards, caps at 17, and uses cyclic
reset bases at 24-board boundaries. It is not an indefinitely increasing
loop counter. `native` preserves that behavior; a preset replaces the vector.
Consequently selecting 160 can slow an enemy already moving at native 180.
The current maximum preset cannot make native-180 enemies faster; faster
tables or a different movement clock need a separately measured implementation.

These settings change angular and radial displacement per movement update.
They do **not** shorten segment timers or launch spacing. Thus a changed
formation vector can change its route geometry, not just its completion time.
The live route and warning forecast use the same selector, but the four entrance
bins and calibrated arrow artwork still require their geometry tests at each
proposed setting. Do not assume existing arrow validation covers a new speed.
The current exhaustive geometry fixtures explicitly test `native`; add
profile-specific geometry fixtures and bin proofs before shipping an override.

## Bonus-stage timing

`bonus_speed_percent` currently stores the **increase above stock**, rather
than the table's 100%-baseline value: `0` runs one native
movement/route tick per frame (Bonus `100`); `50` retains alternating one/two
ticks (1.5x, Bonus `150`).
`bonus_launch_spacing_percent` is **relative to the stock wait**: `100` uses
it exactly; `125` adds `floor(wait/4)`. These are independent per-loop settings.
Only these measured presets are supported; other values fail the build.

Loop 1 (boards 1-24, all six bonus stages) uses **Bonus 100% and Spacing
100%**. Loops 2-11 use Bonus 150% and Spacing 125%. Random entrances,
directions and warnings remain enabled. Bonus enemies still never shoot.

The bonus clock multiplies the selected formation vector, so leave
`formation_vector` at `native` for stock bonus displacement. Warning forecasts
use the same bonus-clock flag as live movement. The existing four entrance bins
are verified at both clocks, including the native predictor's 64th allowed step.
Bullet/player speed, scores, launch counts and sound timing are separate.

## Firepower settings

| `enemy_fire_percent` | Eligible opportunities / 64 frames per actor phase | Relative to original Gyruss opportunities |
| --- | --- | --- |
| 100 | 5 | 125% |
| 120 | 6 | 150% |
| 160 | 8 | 200% |

The percentage is relative to **current Nova**, whose baseline already adds
25% to the original eligibility schedule. It measures opportunities to try
shooting, not guaranteed bullets. Existing DIP/stage firing windows, aiming
cone, radius, cooldown and population gates still apply. There remain at most
eight bullet slots; saturation can make an increase less visible.

The presets open additional 16-frame quarters of the existing 64-frame phase
schedule. They preserve coordinated aiming approximately 30 degrees either
side of the current ship and bullet inward speeds 100–133% of native stage
speed. They do not add multi-bullet allocations to one firing call.
**Chance-stage enemies never fire**, regardless of this setting.

## Editing and verification

Edit the five settings in `progression.json`, then run the normal Nova build.
It regenerates `progression/table.asm` and assembles. When compensation changes,
it balances the audited native checks in source and reassembles before
validation and packaging. Do not edit the
generated table or binary ROM files. Keep the Markdown reference updated when
changing the defaults.

Use `-SkipDeployment` while evaluating a new ramp. Run
`tools/test_progression.py` for selector/parameter-copy fixtures, then the
existing movement, entrance-bin/origin/arrow, firing, chance-score and actual
gameplay suites. Test the affected upper boards with the developer selector,
including deaths, both player turns and adjacent loop boundaries. Recheck
dense-scene NMI timing against the unchanged 16.5000165 ms limit. Selector
fixtures alone do not approve a faster profile for gameplay or physical hardware.

The native overall-stage counter is eight bits. This table covers boards
1–256; when that counter wraps, profile selection starts at row 1 again.
It does not claim an unlimited monotonic loop progression. Extending the
counter requires another audited state allocation and player-save design.

## ROM and RAM implementation

Each loop is one byte: formation bits 0–1, autonomous movement bits 2–3,
firing bits 4-5, bonus +50% movement bit 6, and bonus 125% waits bit 7. The eleven bytes live at `4122..412C`.
The former 15-byte parameter record at `4122` exactly duplicated `42CD`;
its only native parameter-pointer references now occupy `41E3/41E5` and use `42CD`.
The original canonical source remains the evidence for the identical record.
The parameter-pointer table now uses two distinct-phase words per row; its
space saving holds the direction selector. All native records, integrity loops
and failure branches remain.

`4171` still chooses the same parameter record using native stage/DIP/phase
logic. Its compact copy writes the same fifteen RAM destinations in the same
order. At `4194` it also selects `floor(9609/24)` and caches the profile in
`9B2D`, scratch actor field +09. Forecast `26EF/4EDB` does not consume that
field; it is separate from the neighboring warning clock at `9B2C`.
The allocation stays within the existing 48 bytes at `9B00..9B2F`.

Callers `2E69`, `2EF6`, `3608` and `3618` do not consume the loader's final
BC/HL/flags; A and the selected record's final DE address are retained.
Death and regular-stage refresh reload the cache for the current player.
Normal chance stages inherit the same loop's preceding regular-board cache.
The development-only selector additionally seeds it when jumping directly
to a different loop's chance board; the shipping ROM needs no Lua support.

`41D0/41D3` select formation vectors. Autonomous movement at `4ECB`
masks profile bits2-3 directly: they already equal native44A2 indices4/8/12.
A zero preset reads the same960A index as stock; both paths share one lookup
and fall into4EDB. The previous4AD2 helper stays intact but is no longer called
from this hot path. Removing that per-actor detour recovers interrupt margin
in dense combat after the bonus timing changes. The warning
cell draw loop was shortened equivalently to recover that space, after all
background captures. `335A` masks eligible firing quarters; its space comes
from sharing the real and virtual chance movement tick at `0BDC`.
The fifteen encoded parameter destinations remain inside `4194..41DE`.
No chips, actor records, bullet slots or graphics codes are added.

Chance entry actors branch around the entire shooting attempt at `26E2`,
before entering the same native renderer. The general `2BFC` chance veto
remains for other callers. This removes unnecessary eligibility/window work
without enabling fire; a prior candidate
exceeded the late-chance NMI deadline and was rejected.

The build's two assembly passes may update only the audited dead `0C97` byte,
unused profile-tail byte `412D`, and discarded low-ROM-read operand at `5FB0`.
The eleven profile bytes end at412C; no native8-bit board selects412D. Both
former parameter pointers still alias42CD.412D restores the original1B sum
over40A0..419F so057F's fixed ADD E5 / JP NZ4876 still permits the title logo.
This dependency covers loader code and is enforced independently of the
title-block XOR. See [visibility and title checks](WARNING_VISIBILITY_AND_TITLE.md).
Other native integrity checks still fail the build if broken. Tests and
reports must bind to the final source and exact package; observed emulation
timing is not a complete physical-board safety claim.

The initial native-profile integration and installed-package comparison are
recorded in [PROGRESSION_VALIDATION.json](PROGRESSION_VALIDATION.json).

The stock loop-1 bonus settings, dense-combat timing optimization, both-clock
geometry checks and exact installed-package comparison are recorded in
[BONUS_TIMING_VALIDATION.json](BONUS_TIMING_VALIDATION.json).
