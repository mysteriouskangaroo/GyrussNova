# Formation launch spacing

Edit [GyrussNova-Tuning.xlsx](../GyrussNova-Tuning.xlsx):

| Control | Column | Applies to | Supported percentages |
| --- | --- | --- | --- |
| Within combat group: gap % (formerly Formation spacing %) | D | Enemies within regular formations, both launch streams | 100, 125, 150, 200 |
| Within chance group: gap % (formerly Bonus spacing %) | F | Enemies within chance-stage formations, both launch streams | 100, 125, 150, 200 |

Both controls are together in the **FORMATIONS** block (C-G). These settings
space out **enemies inside one formation**. They do not set the pause between
whole formations. Native release rules and available slots determine that
transition. The current warnings overlap the outgoing group and never add a
launch wait; about two seconds is a preview target, not a guaranteed pause.
There is currently no spreadsheet control for a between-group pause. See the
[speed and spacing examples](PROGRESSION_TUNING.md#speed-space-between-enemies-and-space-between-whole-formations)
and the [current warning policy](FORMATION_WARNING_SCHEDULE.md#current-overlapping-warning-policy).

100 retains native launch delays. Higher values widen gaps along the same
path. They do not increase enemy travel speed or enlarge paths. Each actor's
initial delay becomes `min(255, floor(native_delay * percentage / 100))`.
Zero delays remain zero, including intentionally simultaneous launches.
For example, a native17-tick delay becomes17/21/25/34 at the four presets.
Long delays saturate instead of wrapping to an unexpectedly short delay.
A wider-spaced group can take longer to finish and leave easier gaps to shoot.

The spacing trial started all eleven trips with Incoming group speed,
Independent enemy speed, Chance-stage extra speed and enemy bullet speed at100%,
and both spacing settings at100%. Other saved tuning values are preserved.
A recoverable pre-migration workbook is at
`build/workbook-migrations/before-formation-spacing.xlsx`.
Movement clocks remain separate from the gap setting; faster movement clocks
also consume launch delays faster. Keep those speeds at100% when evaluating
spacing alone. See the current workbook for your saved settings.

Save the workbook and run:

```powershell
.\build.ps1 -SkipDeployment -SkipPackageChecks
.\tools\Start-Mame.ps1
```

The launcher uses the locally built archive. The installed archive is unchanged;
the expanded engine's original-hardware timing restriction remains in force.
Routine package smoke checks are skipped as requested. Targeted tests below
exercise the exact locally built package and do not approve hardware deployment.

## Implementation

The workbook remains the editing source. The new generated JSON key is
`formation_launch_spacing_percent`; the chance key remains
`bonus_launch_spacing_percent`. Both use validated presets.
The UI labels distinguish regular formations from bonus formations.

Each loop uses one nibble: two bits for regular spacing and two for chance
spacing. Eleven nibbles occupy six formerly padding bytes at table offset124,
loaded to9F96..9F9B. The boot copy stays132 bytes and ends at9F9D; neither RAM,
stack boundaries nor CPU/graphics chip sizes grow. The legacy bit6 cache mirror
for chance125 remains for compatibility but does not choose launch delays.

Source-defined spacing helper1EA0..1EE4 reclaims an ASCII staff-credit metadata span
from the canonical source-built image. It is not a native instruction entry,
a route table or encoded on-screen text. Native direct jump/call and HL/DE
address operands do not point into this span; the surrounding bytes are
preserved. The canonical source stays intact. Exact new helper bytes and
allocation are guarded by the build, including all original integrity checks.
The remaining1EE5..1F14 holds the appearance-driven warning scheduler
([current behavior](FORMATION_WARNING_SCHEDULE.md)).

048C/0BE9 invokes this helper from the shared3581 initializer, including the
53F5 secondary-stream caller. Selection uses the actual overall stage and
chance flag. It preserves BC/DE/HL, actor pointers and the source delay byte.
Division is bounded to six iterations and occurs during actor initialization,
not as another per-frame scan. No actor movement subticks, collision passes,
sprite allocations or CPU clock changes are added.

The warning forecast continues to replay native route geometry. The new
spacing changes launch waits, not the route crossing or arrow direction.
Queued cues and actual releases retain their existing barrier and rapid-clear
rules; the spacing helper adds no separate warning hold.

## Verification

Reproduce the targeted checks with:

```powershell
python -m unittest discover -s tests -p test_tuning_workbook.py
python -m unittest discover -s tests -p test_progression_config.py
python -m unittest discover -s tests -p test_capacity.py
python tools/test_progression.py
python tools/test_random_formations.py --spacing-only
python tools/test_entry_warning_origins.py
python tools/profile_motion_budget.py --stage 73
```

The progression fixture exercises all256 stage selections, all byte-sized
waits at every preset for regular/chance modes, saturation, immutable waits
and register preservation. Distinct per-loop data catches swapped nibbles,
loop-boundary errors and interference between regular/chance controls.
The focused integration fixture executes queued forecasts and actual launch
initializers across all48 route types and all four spacing presets, plus
primary/secondary direct initialization. Origins verify actual predictor
positions and arrows with the100% movement starting point.

These fixtures use source-built CPU images and the exact rebuilt archive.
Diagnostic spacing DATA substitutions exercise each preset without modifying
CPU opcodes, skipping collisions or changing clock rates. They are behavior
fixtures, not whole-game timing proofs. See FORMATION_SPACING_RESULTS.json
for the final package bindings, counts and live timing limits.

Final source build and27 unit tests passed. The exact rebuilt package passed
9,314 progression cases (155,562 assertions),208 focused formation/secondary
integration cases and6,656 warning-origin checks. The15,000-frame live run
recorded zero resets, but regular single-handler peaks reached18.046549 ms
(178 over-budget returns); full outer latency reached33.124023 ms with two
nested entries. Chance peaked15.391276 ms in this scenario. The16.5000165 ms
hardware budget is still exceeded; installation/export remains blocked.
