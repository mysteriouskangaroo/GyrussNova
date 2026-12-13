# Testing and evidence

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

## Combat challenge regression

Run `python tools/test_combat_challenge.py` and
`python tools/test_combat_challenge_gameplay.py` in addition to firing,
multi-wave and orb regressions. Require all four formations on a no-hit
completion, actual bonus firing/travel, same-frame hit exit with no life debit,
native earned-hit payout, cleared enemy shots and a following regular wave.
See [combat challenge test fixtures and limits](COMBAT_CHALLENGES.md).

For chance-stage v2, also run `python tools/test_chance_motion_score.py` and
`python tools/test_chance_audio.py` after the three gameplay recordings.
Require all 26 full-route/orientation traces at150% actual movement,82 native
score-handler cases,120-frame announcement, committed points within five
frames,510-frame music hold, no tally/player-shot sounds and a silent final
100ms before advancement in recorded audio. Preserve screenshots of the
plain announcement and static result total. An audible waveform and sound
commands are scenario evidence, not subjective listening or physical-board
validation. See [current chance-stage details](COMBAT_CHALLENGES.md).

For restored planet travel, run `python tools/test_chance_travel.py` as well.
Require canonical/Nova approach tick and duration agreement, native planet
name and erase commands, tune29, and120-frame plain banner afterward. Keep
screenshots from each exact source-built package. The combat integration
observer separately requires a complete approach before its bonus encounter.
