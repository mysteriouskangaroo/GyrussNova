# Moving slots, bullets and the frame budget

Removing slots helps, but none of these configurations meets the16.5000165ms
budget at125% or150%. These are actual shortened processing pools, not just
lower spreadsheet admission limits. The active source/workbook and installed
ROM are unchanged; four experimental builds live under`build/pool-scan-trials/`.

## Actual compiled pool results

Each candidate runs15000 original-clock frames starting at board73, difficulty8.
Entry and Enemy use the listed speed. Bonus is100%, making chance movement
the same125/150% combined rate. Other tuning values remain as in the workbook,
clamped only to the smaller physical pool. Both regular and chance gameplay
were reached. All ten runs had zero unexpected resets.

| Moving slots | Bullet slots | Combat peak at125% | Combat peak at150% |
| ---: | ---: | ---: | ---: |
| 13 | 10 | 22.865ms | 23.449ms |
| 12 | 10 | 21.608ms | 21.807ms |
| 13 | 9 | 22.805ms | 22.367ms |
| 12 | 9 | 21.649ms | 21.979ms |
| 11 | 8 | 21.007ms | 20.972ms |

Peaks above exclude nested interrupts to compare routine workloads. All fail
even on that basis; full outer peaks, missed deadlines and nesting are retained
in the CSV/JSON. Live outcomes differ because the native refresh-register RNG,
collisions and subsequent formation choices change with CPU timing. Small
differences are not per-slot prices, and150% is not established as cheaper
than125% by a smaller peak in one run.

## Controlled cost of one slot

The fixed-workload benchmark seeds the same actor states, positions and32 clock
phases in each actual compiled image. Its actor timings exclude collisions,
copies, ship/obstacle work and the rest of the NMI. Bullet timings cover only
their update routine, and bullet travel speed is unchanged by Entry/Enemy%.

Removing one busy private actor (13 to12) saves about0.77ms on average at125%,
or0.88ms at150%, in this seeded entry-state workload. On the expensive two-tick
frames it saves1.05ms. Removing one busy bullet (10 to9) saves0.146ms in its
update routine. An empty actor slot saves0.043ms; an empty bullet slot saves
0.034ms. Real savings depend on state/occupancy; copy, collision and conversion
reductions are additional work and are not included in those component prices.

At125%, actors receive an extra complete update once every four frames; at150%
it happens every other frame. Actors in a speed group currently share those
extra-update frames. Both rates can therefore hit the same two-update peak,
with150% doing so more often. This explains why a25% average speed increase
can create a much larger worst-frame workload.

## What the spreadsheet limits can and cannot do

Lowering Center max narrows new center-attack admission. It does not shorten
all compiled scans and does not reduce the native formation-entry batch.
Lowering Bullet max also controls admission, not all fixed processing costs.
The supplemental125% diagnostics found these regular single-entry peaks:

| Center limit | Bullet limit | Peak |
| ---: | ---: | ---: |
| 13 | 10 | 22.865ms |
| 12 | 10 | 22.353ms |
| 13 | 9 | 22.865ms |
| 12 | 9 | 22.353ms |
| 8 | 6 | 22.661ms |
| 0 | 0 | 20.574ms |

The zero/zero diagnostic recorded zero fired shots but did not reach a timed
chance gameplay sample, so it is not a complete-stage pass. Death effects may
occupy projectile storage even with shot admission zero. Formation enemies and
their direct route/return states still move when center-release admission is0.
No global formation-enemy count limit is provided by Center max.

## What125/150% needs

One removed actor or bullet cannot close the measured gap. Even11/8 remains
about4.5ms above budget in these regular scenarios. These tests establish no
safe pool combination for either requested speed; do not extrapolate a safe
count by multiplying or subtracting the averages above.

Formation movement remains a major bottleneck: the11/8,125% peak includes
12.994ms of inclusive enemy work, within which routed updates take11.732ms.
Center and bullet limits cannot remove that route work. The next useful engine
targets are distributing extra actor updates across frames, reducing route
interpreter cost, or allowing fewer formation members to move concurrently.
Each requires geometry, warning, collision and full-frame timing validation.
None is implemented or claimed safe by this experiment.

Some chance samples fit125/150%, while other packages/earlier runs exceed the
deadline at those same rates. Chance stages use ten native entry slots and no
enemy shots; shrinking private center pools does not directly reduce that
active formation workload. No higher chance ceiling is approved here.

## Build and bounds evidence

`tools/prepare_pool_scan_trial.py` creates isolated source projects, shortens
private actor update/hit/wait loops and shot update/hit/star scans, then adjusts
copy sizes and Konami conversion counts. Shared bases0180/01B0 and native ten
entry/orb/asteroid slots remain. Density prefixes cannot allocate retired slots;
cleanup still clears the old larger storage. Guard expectations change to the
explicit experimental counts; collision geometry and native integrity routines
remain checked. All four builds pass assembly/layout/integrity/member checks.

Each experimental archive passes2156 declared bounds checks: retired actors
and bullets do not update, shared-copy gaps keep their canaries, and all256
boards with entry active/inactive stay within compiled admission prefixes.
This is not a full gameplay, raster or physical-hardware validation. Routine
package smoke was skipped as requested; deployment/export remain blocked.

Open [POOL_SPEED_BUDGET.csv](POOL_SPEED_BUDGET.csv) in Excel to sort/filter the
ten actual-pool results. Complete source/package bindings, live reports,
component benchmarks and fixture evidence are in
[POOL_SPEED_BUDGET_RESULTS.json](POOL_SPEED_BUDGET_RESULTS.json).
