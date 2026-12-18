# Warning timing and regular-wave fire

The timing discussion and results below describe an earlier package. The
current appearance-driven scheduler and dedicated asteroid replace that design;
see [Formation warning schedule](FORMATION_WARNING_SCHEDULE.md). The regular
fire-allowance correction remains active.

The warning fallback used the global moving-enemy count (`913E < 3`). That
count includes center attackers unrelated to the current entry, but excludes
an asteroid owning `90A0`. It could publish a warning while the asteroid still
blocked entry, or suppress a warning after the entry cohort had finished.

The fallback now reads `902E`, cleared by the actual `35CA` entry barrier.
`50B2` selects ten native movement slots or six survival entry slots. Thus the
native barrier includes an asteroid in `90A0`, while survival excludes it and
its independent center attackers. Beam endpoints use parked records and do
not directly hold this barrier; a blanket beam veto would hide valid cues.
The warning code does not change actor allocation, release timing or sound.

This is a completion-check correction, not a complete launch forecast. The
existing forward clock still restarts at each actual appearance: 180 regular
frames or 90 chance frames. Caption publication and the rapid-clear override
remain. A consistent warning about 90 frames before a natural launch would
require predicting required-slot availability, including asteroid admission
and remaining travel. Adding a fixed delay for every asteroid/beam would not
provide that. Early kills can still shorten the preview without delaying enemies.

Three stock 15-byte parameter records explicitly set the searched bullet
allowance (`908E`) to zero. The source compiler changes only those fields:

| Record | Field address | Native allowance | Nova allowance |
| --- | --- | ---: | ---: |
| `232A` | `2330` | 0 | 4 |
| `43E5` | `43EB` | 0 | 8 |
| `4465` | `446B` | 0 | 8 |

All other fields and native firing windows/cooldowns are preserved. Chance
stages still never shoot. A configured zero bullet cap remains intentional.
Positive allowances enable firing opportunities, not guaranteed shots.

## Focused verification

`tools/test_hazard_warning_fire.py` passed 1,758 checks in 1,574 emulator frames.
It executes the actual barrier and warning code with declared RAM/register
fixtures for an asteroid, beam, unrelated center attackers, both hazards, and
rapid clear. It then executes parameter loading, window opening and the shot
allocator across 18 progression indices, four DIP boundary values and three
parameter phases, checking the chance veto each time.

The same fixture against the source-built pre-fix warning package fails three
warning cases, demonstrating that it detects the corrected bug. That baseline
already contains the positive bullet allowances; it is not a negative firing
baseline. `tests/test_regular_fire.py` separately compares all 19 native rows
and three phases with the canonical source-built image, permitting only the
three field changes above. Results and exact bindings are in
[the recorded results](WARNING_HAZARDS_FIRE_RESULTS.json).

The local complete archive was rebuilt with `-SkipDeployment -SkipPackageChecks`.
Assembly, structural/native-integrity and archive-member checks passed; routine
MAME package smoke was skipped as requested. These focused fixtures do not
validate live warning lead times or hardware timing. The existing expanded-pool
hardware timing release block remains in force; the installed MAME archive was
left unchanged.
