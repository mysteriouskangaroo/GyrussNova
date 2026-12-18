# Normal bonus-stage stars

Historical correction: the later user-requested reduction is now described in
[Adaptive chance stars](ADAPTIVE_CHANCE_STARS.md). The current code hides
parked-view stars and animates only the adaptive ordinary field. The native
restoration and measurements below describe the previous package.

Bonus stages use the original star animation again. Regular combat retains
its adaptive star reduction; formation speeds and launch spacing are unchanged.

At `0C04`, the bonus frame now calls native `3831` rather than the combat
helper at `9EB0`. Native `3831` animates the ordinary star positions and the
stars occupying dead parked-enemy views. The reduced combat helper updated
only the ordinary positions, leaving the parked-view stars frozen.

The unreachable compensation byte at `0C97` changes from `07` to `EC` to
retain the native `0BC0..0CBF = 31` integrity sum. Native star routines,
integrity algorithms, graphics, sound, physical chip sizes and clocks remain
unchanged. Build validation guards the bonus call separately from combat.

The same read-only before/after observer was run on both packages, starting
at board 4 through the existing development selector:

| Measurement                         | Before | Corrected |
| ----------------------------------- | -----: | --------: |
| Observed bonus frames               |  2,458 |     2,469 |
| Native bonus-star calls             |      0 |     2,469 |
| Reduced combat-star calls in bonus  |  2,458 |         0 |
| Moving nonzero position samples     |  6,330 |    64,194 |
| Frozen nonzero position samples     | 44,254 |         0 |

These are repeated samples, not distinct star counts. Each live scenario
runs 15,000 frames; subsequent gameplay diverges because restoring native
star updates also restores their random-number consumption.

Assembly, exact-package boot, all native integrity checks, five capacity unit
tests and the 85,835-check packaged capacity fixture pass. The live run has
no resets, invalid bullet speeds/aims or helper/table writes. Exact package
bindings and raw results are in [BONUS_STARS_RESULTS.json](BONUS_STARS_RESULTS.json).

The full expanded-capacity trial still fails hardware timing: this run peaks
at 18.352539 ms against 16.5000165 ms, with 75 over-budget returns and no
nested NMI. Its raster audit also records two gameplay tails and ten
decorative-star tails. The overall gameplay scenario is therefore **not a
pass**, despite the corrected animation. Deployment and hardware export
remain blocked; the installed archive is unchanged.

Play the rebuilt local package from the repository with:

```powershell
.\tools\Start-Mame.ps1
```

Reproduce the focused checks with:

```powershell
.\build.ps1 -SkipDeployment
python tools/test_capacity.py
python tools/profile_object_pools.py --raster --stage 4
```
