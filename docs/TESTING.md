# Testing and evidence

## Nova gameplay regressions

Every Nova build checks the assembled CPU images before packaging. The
formation checks cover all 48 regular and bonus patterns in both directions.
They pin the early Jupiter and Mars crossings and the separate paired-stream
crossings. The parked-shot test checks all 64 movement phases and 256
orientations. Failures stop the build. See `src/gyruss-nova/build/aim-regressions.log`.

CI also runs `python tools/test_entry_bins.py --nova-model` on the source-only
build. Each distinct speed pair in the workbook gets 436,207,616 cases,
including both starting fractions, both signs, 16 rotations, all four bonus
phases and both sprite centering modes. Each arrow and symbol must overlap the
ship at its first crossing. The firing bearing can differ by at most one
angle step for center exits or three steps at the outer orbit.

For MAME, build a local ZIP once and leave it unchanged during the suite.

```powershell
./build.ps1 -SkipDeployment
python tools/run_gameplay_regressions.py --quick
python tools/run_gameplay_regressions.py
```

The full command includes the quick tests. It keeps running after a failed
scenario and returns a failure if any check fails. Reports and individual
logs go under `src/gyruss-nova/build/gameplay-regressions/`. To investigate a
specific failure, run its test directly.

| Test under `tools/` | What it measures |
| --- | --- |
| `test_arrival_timing.py` | All six planets, complete ship travel updates, ordered reads of all 128 round-check bytes, and return to state 4 |
| `test_input_latency.py` | Single and paired shots, left and right turns, and the first corresponding video sprite writes in states 5, 6 and 7 |
| `test_jupiter_aim.py` | 512 aimed launches on the two possible Jupiter and Mars crossing bearings, including the gold pulse during fire |
| `test_input_latency.py --upper-loops` | The same one-frame controls in active play on boards 25, 49 and 73 |
| `test_hovering_collision.py` and `test_collision_motion.py` | Real projectile travel, parked and moving targets, nearby misses, both weapon modes and score commits |
| `test_formation_warning_gameplay.py --walk --no-fire` | All 48 formations in a 24-board first-loop tour, including placement, direction, removal and timing |
| `test_loop_timing.py` | All 96 boards with the compiled loop profiles, movement and repeated fire. Measures update time and counts late updates by loop |

The frame limit is 1/60.606 second, about 16.500 ms. The timing probes
measure the main CPU interrupt from $0103 through $01A8 at the normal
emulated clocks. Input tests separately require one emulated frame from the
input request to the corresponding sprite writes. A single late update
fails the timing test even if the controls pass.

The four-loop test launches one headless MAME instance per loop. The
developer picker selects boards, retaining the workbook and game clocks.
The test requests alternating 80-frame turns and repeated fire. It requires
all four group releases on each board and observes another 120 frames after
the last release. It uses the extra-lives test DIP and otherwise leaves
gameplay to the emulated CPUs. The report in `build/loop-timing/report.json`
under the Nova tree identifies the peak state, measured updates, beam
samples and late updates on each board. This is sampled play. It cannot
cover every random combination, a continuous four-loop run, host input
polling, monitor latency or physical-board behavior.

### Round-end timing

On the final travel update, state 21 resets the ship and can seed the
parked enemies before running the round check. The Nova loop at $0DA8
accumulates two adjacent bytes per branch. It still reads $0500 through
$057F in order, checks for $C9, resets on mismatch and returns at $0DB9
on success. The loop saves 2,111 Z80 cycles per arrival. The measured check
fell from 1.427 ms to 0.740 ms. In the six-arrival test the slowest complete
update fell from 16.538 ms to 15.851 ms. Gameplay timing and input tests
must pass independently.

### Results after the round-end change

On the build with source ID `05544bedb73f`, the first-loop tour without
fire completed 35,005 frames with a peak of 15.918 ms. It checked 143
crossings across all 48 formation types with zero placement errors. The
earlier tour peaked at 16.715 ms. All 24 control tests took one frame,
including active play at the start of each of the four loops.

The separate firing tour below covered all four group releases on boards
1 through 96. It **failed the 16.500 ms limit** on 14 of 139,947 sampled
updates. Every board with a late update peaked in regular combat (state 7).
Keep the strict deadline. These measurements are a reference for comparison,
not allowances for future builds.

| Loop | Boards | Updates | Late | Peak | Boards with late updates |
| ---: | ---: | ---: | ---: | ---: | --- |
| 1 | 1-24 | 33,008 | 1 | 16.728 ms | 3 |
| 2 | 25-48 | 35,651 | 3 | 16.763 ms | 26, 33 |
| 3 | 49-72 | 35,317 | 8 | 16.967 ms | 49, 53, 59, 61, 63, 67, 71 |
| 4 | 73-96 | 35,971 | 2 | 16.861 ms | 79, 95 |

The highest peak occurred on board 67. These runs used the compiled
spreadsheet values with normal movement and firing. They did not change
slots, reduce the star count or lower the game speed.

For guaranteed orb appearances, also run `python tools/test_guaranteed_spinners.py`
and `python tools/test_guaranteed_orb_gameplay.py`. They cover the original
zero/low-population skip, pending-wave blocking, busy slots and actual native
wave completion after orbs. Ordinary spinner observers require a group before
every regular-wave clear; challenge classification uses the stage cycle, since
the native challenge flag is cleared before the advance. See
[required-orb behavior and tests](GUARANTEED_ORBS.md).

For random spinning-ball placement, run `python tools/test_spinner_circles.py`
and `python tools/test_spinner_gameplay.py`. The first executes actual packaged
code and checks native-table sprite bounds; the second records ordinary
real-input groups/death resets and a separately declared one-byte seeded
integration scenario. See [spinner behavior and evidence](RANDOM_SPINNER_CIRCLES.md).

For the current wider/faster build, also run `python tools/test_bullet_travel.py`.
It executes the source-built incoming-shot updater and measures ten-update
displacement plus exact ticks to the player's collision orbit. See
[wide spread and incoming speed](WIDE_SPREAD_SPEED.md). A launch-velocity
range check alone is insufficient to demonstrate observable speed variation.

The current spread assertions and measured targets are described in
[coordinated spread](COORDINATED_SPREAD.md). `tools/test_firepower_gameplay.py
--jobs 3` runs independent scenarios in parallel with separate runtime folders;
the default remains sequential. A pass requires left/centre/right live targets
in addition to the existing transition, integrity and timing checks.

Run `python -m unittest discover -s tests -p 'test_*.py' -v` for ROM-free
failure checks. These cover chip identity/capacity/address/encoding,
external/binary source input rejection, native integrity checks, vectors,
merged archive preservation, stale package invalidation, conflicting installed
sets, deployment rollback and first-backup retention. An actual source-only
assembler test denies reads to any `roms/` path and fails if packaging, MAME
or deployment is called. CI runs only this flow and `-SkipPackaging` builds.

Each local build records `structural-verification.json`, `verification.json`,
per-chip assembly logs/listings/symbols, `package.json` and `mame-smoke.json`.
Variation builds also record `deployment.json`. Source and tool digests bind
these records to their input; archive/chip hashes identify generated outputs,
not expected original ROM binaries. Complete archives and build evidence stay
local, while a concise initial validation record belongs in documentation.

The Lua smoke scenario runs 1,100 frames against an isolated copy of the exact
complete generated archive. It verifies loaded bytes for every source-built
gameplay/graphics/PROM chip, pulses coin/start/fire ports, checks the asserted
and released bits, samples changing work/video/shared RAM and main CPU PCs,
checks the physical shared-RAM alias, and counts sprite-RAM writes by the
Konami-1 after startup. Frame-boundary Konami PCs often sample its wait loop;
they are not a reliable measure of sprite CPU activity. The tap must remain
captured/alive until sampling or Lua garbage collection removes it.

This smoke test does not independently prove accepted credits, a semantic
game-start state, enemy routes, hit detection, scoring correctness, all
diagnostics, audio playback or physical timing. Screenshots provide a useful
visual control but are not substitutes for scenario assertions. Sound is
disabled in this narrow test and preserved unchanged in the archive.

Future focused tests must cover the actual requested change and the relevant
worst case: simultaneous enemy/asteroid/projectile density, object allocation
and release, collision/scoring preservation, player death, stage transitions,
attract and both-player lifecycles. Retain source-built baseline comparisons
and establish allocation ownership from cold boot onward before reusing data.
Measure interrupts/raster deadlines and shared-RAM handshakes. Interactive
gameplay and actual-board timing/chip review remain required.

## Copyright and round-transition regression

The following equality comparisons describe the copyright-only change.
They intentionally reject later gameplay divergence. For the current enemy
firing variant, run `python tools/test_enemy_fire.py` and
`python tools/test_firepower_gameplay.py` instead; see
[enemy firepower](ENEMY_FIREPOWER.md) for assertions and limits. The latter
requires real-input clears/challenge/death transitions and intact delayed
integrity checks at difficulties1,5,8 without requiring identical actor traces.

Use `./build.ps1 -SkipDeployment` to assemble, package and smoke-test a candidate
without replacing the installed set. A final normal build deploys it.
`python tools/test_copyright.py` compares9000 frames of default-DIP title,
attract, credits and start against the source-built canonical package.
`python tools/test_gameplay.py` uses joystick/fire input and the native255-lives
DIP for15000 frames. It requires multiple actual wave clears, return from the
round-end integrity check and no restart, and compares actor/rule/score/output
state every frame. Neither script writes RAM or ROM. Add `--installed` to
exercise the deployed variation. The long-run DIP is a test setting, not a ROM
change; this scenario does not validate normal life limits or every rule.

Challenge IDs36-39 index past the36-entry formation-coordinate table into
copyright data. Their copied0C/0D fields can differ without being used by the
challenge routes. The comparison permits differences only in those coordinate
fields and separately requires zero native reads by every reconstructed
coordinate consumer. Every other observed actor/rule/score/output byte must
match. Preserve both the raw-difference report and this read audit; do not
silently discard unexplained state differences.

## Chance-stage regression

Run `python tools/test_combat_challenge.py`,
`python tools/test_chance_motion_score.py`,
`python tools/test_combat_challenge_gameplay.py`,
`python tools/test_chance_audio.py` and `python tools/test_chance_travel.py`,
in addition to firing, multi-wave and orb regressions.

Require zero bonus enemy shots at difficulties1/5/8, actual player kills,
four groups/40 targets, intact life/power-up/per-life state, static100 x
kill-count and total, immediate unchanged awards, cleanup and regular play.
The shared590E pass must remain: it also handles player-shot collisions.
Compare26 canonical route/orientation traces against both stock and150%
movement (52 Nova traces) and82 native
award cases across both players. No countdown or tally/player gun sounds;
keep510 result frames and the completed native tune/fade in captured PCM.

Native planet approach must match the source-built canonical game's timing,
geometry, planet name/erase and travel music. Review screenshots from the
exact candidate, including planet, plain120-frame banner and full static
results. Bind source/archive/script/screenshot/audio identities and prove
normal deployment preserves the tested member bytes. Use `tools/test_firepower_gameplay.py --resume-completed --reuse-challenge-observers`
to reuse matching completed base scenarios from the observer-only bonus runs.
Source, archive and both Lua scripts must match; all multi-wave, death, integrity,
spread, pool and NMI assertions are still required. The report records provenance.
These are emulator
scenario checks, not subjective audio review or physical-board validation.
See [chance-stage implementation](COMBAT_CHALLENGES.md).

## Developer rack skip / selector

`python tools/test_developer_controls.py` executes256 sequential native0DBA
initializations in a declared RAM fixture, compares all computed selection
indices and runs real boot/input with the actual developer helper. Check
F1 edges, selector confirmation/cancel, skipped chance stages, boards 25/49/73,
the board 96 ceiling, rejected out-of-range requests, deferred skips,
return to 1, preserved score/lives/current player/per-life state,
no reset/nested NMI and observed NMI deadline. Sound-queue cursors must be
reset in isolated initialization fixtures because they do not run the native
main-loop queue consumer. This reset is never done in shipping gameplay.
See [controls and launcher options](DEVELOPER_CONTROLS.md).

## Three-warps formations

Run `python tools/test_three_warp_formations.py` for all initializer rows,
complete reflected entry routes and native2x vector equivalence, then the
observer-only chance gameplay at difficulties1/5/8. Those runs also require
opening3/2/1 Neptune captions and the complete base gameplay assertions;
reuse them with `--reuse-challenge-observers` when collecting the firing report.
Keep the developer selector aligned with chance boards4,8,12,... and verify
all256 stage indices. Retain exact-package screenshots/audio and source-bound
regressions for firing, travel, spinner placement/required appearances and
round integrity. Source build and emulation do not establish hardware safety.


`python -m unittest discover -s tests -p test_formation_model.py` checks the
isolated authoring model's four modes, all256 polar angles, composition,
replay and preserved route IDs/waits. It uses no ROMs or emulator. It does not
replace the native initializer and full-route integration scenarios above.


## Wave music

`python tools/test_wave_music.py` covers72 start/resume music cases per tree
(all six planets, both players), then canonical/Nova ordinary-input gameplay
with read-only selection and C100 delivery observation. Require Neptune's
opening25, then27 and28, normal26/27/28 elsewhere, resume without intro,
multiple native clears/integrity returns, death, no reset or nested NMI and
preserved chance-stage behavior. See [wave music](WAVE_MUSIC.md).


## Warp-caption rendering

Run `python tools/test_warp_caption.py` after stage/display changes. It covers
768 native color cases per tree and observes actual glyphs, color/bank/flip
attributes and blank cleanup through all three opening Nova announcements.
Read the source-bound reports and inspect1-WARP plus post-cleanup screenshots.
A correct12E text enqueue is insufficient. See [caption fix](WARP_CAPTION.md).


## Orb recovery after death

Run `python tools/test_orb_stage_death.py`, followed by the guaranteed-orb,
placement and spinner gameplay runners. Check recovery on the first
respawn, including a single remaining enemy, and suppression on later
respawns. Verify player isolation, pending cancellation, normal wave
completion and a fresh count on the next regular stage.
See [orb death rules](ORBS_AFTER_DEATH.md).


## Formation direction by wave

Run `python tools/test_random_formations.py` for2,638 physical-Z80 fixtures,
including240 forced counterclockwise2-warp groups and240 random1-warp groups.
Each of the24 regular types must retain all four entrance bins and both
random directions on1-warp;2-warp direction must be independent of that bit.
Both cocktail sides, paired streams, queued/released transforms, native launch
waits, warning timing/ownership and unchanged copy layout remain covered.
`python tools/test_progression.py` separately proves the compacted parameter
pointer table against the source-built canonical loader's records in1,456
parameter cases. Keep all firing slot/cone guards and earlier regressions.
Run the ordinary warning gameplay observer and both24-stage tours for actual
rendered origins/arrows, all48 types, native checks and interrupt timing.
See [direction rules](FORMATION_DIRECTION.md).


## Warning orbit and READY residue

Run `python tools/test_warning_cleanup.py` and
`python tools/test_warning_death_gameplay.py`, then the full warning geometry
and ordinary/gated/full-fire tours. Inspect the READY screenshot. Require
first-NMI erasure, no leftover glyph under a changed palette/bank, preserved
native glyph/color takeovers, no cold reads before RAM initialization, and
exactly one sound drain per NMI. Both emanations must independently intersect
their actual crossing sprites; outer markers now use the native111px ship orbit.
See [placement and cleanup](WARNING_ORBIT_AND_CLEANUP.md).

The accompanying firing optimization also requires
`python tools/test_shot_arithmetic.py`:4,096 full physical initializer calls
per source-built prior/current package against independent field arithmetic.
Keep the firing/travel regressions and unrestricted dense tour; arithmetic
equivalence alone does not prove timing or gameplay.

## Visible warnings and GYRUSS title

`python tools/test_title_logo.py` requires the real cold-boot logo in canonical
and Nova packages:196 glyph/color cells, successful title-check/draw entries,
zero failure entries, snapshots and video comparison outside the explicit
combined GYRUSS NOVA/Cownami redesign. Structural checks
also reject the wrong40A0..419F sum or an altered057F loop/failure branch.
The unit mutation test corrupts412D and requires that rejection.

The warning observer now checks visible columns2..29 for every glyph AND
arrow, rather than only8400..87FF. Its tours capture every chance batch on
all six planets. Keep the exhaustive individual-emanation overlap proof after
changing the200px clamp; complete visibility cannot replace crossing accuracy.

For the combined title, also run `python tools/test_title_gameplay_art.py
--baseline <preserved-pre-logo-candidate>` after both tours. Its96 matched
screenshots and tour observations must remain identical. See
[logo authoring and allocation](GYRUSS_NOVA_LOGO.md).

Bonus timing is now per loop: loop1 is stock movement/spacing, later loops retain
150% movement/125% spacing. `test_combat_challenge.py` covers all four independent
clock/spacing flag combinations. `test_entry_bins.py` proves both clocks using
the unchanged30-degree arrow limit and individual emanation overlap, including
step64 of the native forecast. Fine-angle predictor fixtures retain both clocks;
stock bonus arrow accuracy is required at every shipping discrete bin. Unselected
fine stock angles are still checked for exact predictor output, but are not
claimed as shipped entrance choices.

The gated warning tour may replay a stage up to three times if every eligible
actor for a missing stream has died or left entry before its crossing can be
observed. It records `missing_leader_stage_retries`, clears that stage's batch
completion bookkeeping and uses the existing developer selector. Retries never
create origin/direction observations or relax overlap/angle checks. Shots from
an earlier batch can still hit a tracked leader while new fire is withheld.


## Compact survival center

For the current undeployed13-mover/10-bullet experiment, first read
[13/10 trial](THIRTEEN_TEN_TRIAL.md). Run its focused fixtures and both original-clock
CPU/raster profiles with `-SkipDeployment`; inspect timing/queue results even
when the measurement command exits zero. It cannot be installed/exported through
the normal build flow. [Capacity trial](CAPACITY_TRIAL.md) retains earlier failures.
Historical ten/eight-pool fixtures below are not proof for its relocated layout.

Run `python tools/test_survival.py` for native3760 destination equality and
`python tools/test_survival_collision.py` for actual590E hits at every displayed
parked position, single/double shots, rotations, misses and actual50-point BCD
awards. Require432 hits and432 misses, no repeat award and unchanged cohort
counter. The same fixture with `--baseline` must reproduce the cross-ring
identity bug in the preserved b41af3e964d8 source-built package. Keep ring
identity order0..35: native collision scans a fixed twelve-record pool per ring.
Also run `python tools/test_hovering_collision.py`: static coordinates alone
miss the9476 ring displacement and alternating-check traversal gap. This test
executes the full enemy update, all36 actual parking destinations, single and
paired shots,64 firing phases, actual score commits and angular/radial misses.
`--before src/gyruss-nova/build/collision-hover-before/2b09876855ff` must fail
the hit assertions in that preserved source-built image; the runner succeeds
only when that negative control reproduces the defect.
Run
`python tools/test_background_update.py` for34 physical before/after parked
enemy cases. The latter consumes only a declared variable/output RAM fixture
and preserved source-built packages, never original CPU ROM inputs. It compares
all9000..9B3F RAM and ordered writes, including a captured NMI continuation.
The1137-cycle reduction predicts16.461263ms for the formerly16.831380ms scene;
require both complete warning tours and density/death gameplay to pass anew.
Native write equality and a timing projection do not establish hardware safety.

`python tools/test_survival_start.py` observes a natural board6->7 transition,
requiring no center targets or enemy artwork throughout ship travel20/21, native
1BE0 completion and172E ship reset before0DA2 seeding, complete twelve initial
views before combat, and an attack within four combat frames. `--baseline`
must reproduce premature travel-time creation in preserveddfc5ba2bf548.
The observer retains native3831->3938 transition stars: only code26/colors4..7
with actor=0 are allowed. The runner verifies the producer against canonical
source-built code and rejects overlap with parked-enemy art. This exception
cannot hide a seeded enemy, which has a live actor and distinct artwork. The physical survival fixture also checks all eight
candidate-group starts, ignored idle timers, busy-slot suppression, native orb
priority and bounded fallback allocation.

The background equality fixture's full-NMI case now seeds R=27 once at the
first2C86 sample to isolate unchanged background work from the controller's
different instruction history. Exact RAM/ordered writes and native bounded
sampling retries remain required. The real-input/density/timing tests do not
normalize refresh or override projectile speed.
