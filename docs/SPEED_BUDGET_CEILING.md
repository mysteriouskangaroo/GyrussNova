# Measured speed ceiling

There is no budget-safe overall speed recommendation yet for the current
13-mover/10-bullet engine and workbook admission settings. Even100% Entry,
100% Enemy and100% Bonus exceed the16.5000165ms deadline in regular combat.
The highest tested chance-stage combined speed below budget is100%.

## Original-clock trials

Each row combines two15000-frame scenarios starting at boards49 and73,
including regular waves and the following chance stage. Difficulty is8.
Counts, shot/obstacle tuning, fire opportunities and launch spacing retain
the workbook values. Only the three speed settings use declared diagnostic
DATA substitutions; instructions, CPU clocks and collision processing remain.
The workbook and compiled ROM were not changed to these trial settings.

| Entry | Enemy | Bonus | Chance combined | Peak regular | Peak chance | Chance over-budget returns |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100% | 100% | 100% | 100% | 19.174ms | 15.087ms | 0 |
| 100% | 100% | 125% | 125% | 19.174ms | 18.666ms | 55 |
| 100% | 100% | 150% | 150% | 19.174ms | 19.335ms | 91 |

Peaks in this table exclude nested entries for comparison. The results JSON
also retains full outer NMI latency, nested-entry counts, regular over-budget
counts, section attribution and exact archive/source/observer bindings.
All six scenarios had zero unexpected resets. That does not make their
missed deadlines acceptable.

## Recommendation

Use100% combined chance movement as the provisional ceiling for the tested
scenarios: Entry100% times Bonus100%. Entry125% with Bonus100% is125% combined
and does not fit this recommendation. A100% chance result still needs broader
all-formation/lifecycle testing on the actual compiled candidate.

For regular combat, no supported percentage tested here meets the budget.
A150% or125% recommendation would be misleading when100% already peaks at
19.174ms, about16% above the deadline. Do not derive a speed by multiplying
16.5 by the observed frame-time ratio: fixed work, object/hazard overlap and
whole-update bursts make that extrapolation unreliable. Speeds below100%
are not implemented presets and would not remove the fixed workload.

The regular100% peak occurs during simultaneous entry/attacker/projectile
and obstacle work. In the board75 peak, inclusive enemy work is8.376ms,
projectiles1.355ms, collisions1.443ms, asteroid1.364ms and beam0.857ms.
The actor/route timers are nested inside enemy work; do not add those again.
Remaining prologue, ship, player shots, effects and epilogue work also count.
This is a broader engine/density budget problem, not only the speed setting.
Further optimization or workload tuning must precede a hardware-safe overall
ceiling. Keep deployment/export blocked and preserve the collision/geometry
requirements.

The [render optimization](MOTION_RENDER_OPTIMIZATION.md) and its identical
actor comparisons describe the change tested here. These results supersede
no historical package bindings. Full measurements are in
[SPEED_BUDGET_CEILING_RESULTS.json](SPEED_BUDGET_CEILING_RESULTS.json).
