# Adaptive combat stars

The implementation/results below describe the completed15/12 star experiment.
The current source reduces the gameplay pools to13/10 while retaining this
star policy during regular combat. Chance stages now use the same reduced
field and explicitly hide the extra parked-view stars. See
[adaptive chance stars](ADAPTIVE_CHANCE_STARS.md); the older native-star
correction in BONUS_STARS.md is retained as history.
See [current trial and measurements](THIRTEEN_TEN_TRIAL.md).

Combat now has fewer decorative stars as moving enemies and enemy bullets
increase. When crowded it can have no stars at all. Optional stars yield to
gameplay graphics in each native regional sprite queue. Planet travel keeps
its full native star effect; native ship-death particles are retained.

## Editable density rule

`capacity/stars.asm` computes pressure from the previous completed moving-record
count at922E plus the current number of liveFF enemy bullets. It uses:

`star positions = max(0, 4 - floor(pressure / 4))`

| Moving records + live enemy bullets | Star positions | Maximum sprite pieces |
| ---------------------------------- | -------------- | --------------------- |
| 0–3                                | 4              | 8                     |
| 4–7                                | 3              | 6                     |
| 8–11                               | 2              | 4                     |
| 12–15                              | 1              | 2                     |
| 16 or more                         | 0              | 0                     |

The stock eight positions use sixteen pieces. Each position is kept or hidden
consistently instead of alternating stars between frames. New visible stars
re-enter using native radius/color behavior. The cached mover count can lag a
new entry by one frame; regional admission still protects gameplay priority.

Only visible positions receive native movement/color/RNG work. Hidden paired
outputs and the eight retired original enemy-shot views are cleared during
live combat. These retired views are decorative now that actual enemy bullets
use9E50..9E7F. Player volleys/pickup outputs and all real bullet/enemy states
are untouched. When the ship is dying, the helper uses original3804 so it does
not erase native death particles sharing the old projectile display space.

Regular combat call08B3 uses the reduced helper. Chance call0C04 first clears
the36 unused parked-view radii, then uses the helper's live path9EB7. This
prevents frozen parked-view stars. The travel/approach handlers,
including3804/3831/38EF/3938/3A37, remain byte-for-byte native. They restore the
full travel effect from the current star positions; combat intentionally changes
star positions and cosmetic random-number consumption.

## Renderer correction and priority

The earlier prototype confused the last mirrored output address with the
converter's input cursor. Native auxiliary conversion ends with U0158 although
its mirrored outputs reach0177. Adding8 therefore started the added pass at
0160, not0180. That could interpret star outputs as objects and omit later
extra movers. Its448-case fixture only seeded the first extra slot and missed
the error. Those earlier clipping estimates are not isolated star-density tests.

The new pass receives explicit0180 input and converts all twelve enemy shots
and five extra movers before optional auxiliary stars. Star appends check the
original23/41/41/23 regional caps. Only auxiliary code26 with its high sprite
bank bit clear can be dropped; unrelated artwork and gameplay remain eligible.
This does not increase regional capacity or guarantee that an arbitrarily
concentrated set of gameplay sprites fits.

## Hardware footprint and validation

The two existing board CPUs copy512 bytes of raw Z80 payload from the same
Konami ROM at cold/main-only warm boot. The new104-byte segment uses mapped
RAM9EB0..9F17, with quota byte9EAC. The existing stack remains above it in the
observed scenarios: lowest measured address9FC8, with no code writes after boot.
Test return stubs moved to9F40 so they cannot overwrite the helper. No clocks,
physical chip capacities, graphics, sound ROMs, scoring or gameplay pools change
for this feature. Konami physical sumFEE8 and native main integrity checks remain.

Focused packaged-code tests pass61,285 checks, including all416 pressure/bank
combinations, all five movers and twelve bullets (2,528 geometry cases), death
fallback, warm reset, score/code preservation and saturated regional star priority.
Build/encoder/policy/deployment tests also pass.

Natural-start and board17 runs each execute15,000 frames at difficulty8. Both
include deaths and a chance stage, native round-check returns and no resets.
Both record zero raw queue tails and zero clipped gameplay sprites; all five
star quotas occur naturally, with fifteen occupied movers observed. These are
specific emulator observations, not an exhaustive density or physical-board test.

**The15/12 expansion still fails CPU timing.** The natural run reaches18.532878ms
and the late run19.206706ms against16.5000165ms. Both observe nested NMI entries.
The late slow frame spends about9.23ms in actor updates. Removing stars does
not solve that enemy-processing cost. Deployment/hardware release stays blocked;
the updated candidate is playable locally using `tools/Start-Mame.ps1`.

Reproduce with:

```powershell
.\build.ps1 -SkipDeployment
python tools/test_capacity.py
python tools/profile_object_pools.py --raster
python tools/profile_object_pools.py --stage 17 --raster
```

Source/package/script-bound evidence is in
[ADAPTIVE_COMBAT_STARS_RESULTS.json](ADAPTIVE_COMBAT_STARS_RESULTS.json).
