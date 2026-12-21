# Accelerated formation movement

For the current compiler policy and faster incoming-only settings, see
[single-pass formation movement](FORMATION_FLIGHT.md). The general
clock described below still handles extra Chance or independent speed.

See [enemy firing schedule](FIRE_SCHEDULE.md) for subsequent changes
to shot timing checks and their measured cost.

The normal workbook still builds the same main and sub CPU images as
[the preceding pass](COMBAT_PASS.md). It retains 12 ordinary movers, a
dedicated asteroid and 10 enemy shots. No slot order or workbook change
is required. An accelerated movement profile selects the optimized code
at build time. Applying the faster route reader to the standard build
also changed the encounters and introduced late updates in two test runs,
so the standard path keeps its previous instructions.

## What changed

* The build compiles 47 route pointers. It owns 17 streams in two fixed
  regions and checks the other 30 references against the source-built
  canonical image. The new reader indexes the pointer page directly
  and preserves mirrored headings, page crossings and both exit codes.
* Python expands eight vector banks to check the increments at all 32
  headings. It emits the quarter tables and short sequences of 16-bit
  additions. This shares the existing vectors and avoids storing another
  1,024 bytes of doubled and quadrupled vectors.
* A straight two-tick regular step loads the angular and radial increments
  once, keeps them in registers and writes each position once. Turns,
  state transitions and intermediate pose changes retain their individual
  steps. Chance movement keeps its own two- and three-step rule.
* Each movement state selects the low byte of a clock address on the
  same RAM page. The 16-byte actor and 8-byte view stay in place. The
  extra movement ticks do not create extra opportunities to fire.

## Same inputs

Mean time per actor update in microseconds, measured on the emulated CPUs.
The comparison checked 2,304 actor cases and 448 paired updates including
the resulting state, firing and phase.

| Update | Previous | New |
|---|---:|---:|
| Straight | 714 | 548 |
| New segment | 850 | 659 |
| Turn | 947 | 850 |
| End of route | 912 | 856 |
| Landing | 989 | 924 |
| Return | 1,025 | 952 |
| Independent | 357 | 342 |

The standard motion replay passed 179 paths with 34,773 samples. The
accelerated replay passed 513 paths with 70,463 samples. Both builds
matched 816 rotated and mirrored route paths. These checks exercise
motion and firing separately from the full-frame timing measurements.

## Full runs

Each tour starts at the indicated stage. The deadline is 16.5000165 ms.
The table counts completed updates without an interrupt inside them.
Nested entries are counted separately. Random encounters can differ
between builds, so the matched tests above give the better comparison
for an individual update.

| Start | Incoming speed | Late regular / total | Peak regular ms | Late Chance / total | Nested |
|---|---:|---:|---:|---:|---:|
| 25 | 100% | 0 / 12,191 | 15.981 | 0 / 1,909 | 0 |
| 27 | 100% | 0 / 12,226 | 16.188 | 0 / 1,874 | 0 |
| 49 | 100% | 0 / 12,020 | 16.291 | 0 / 2,080 | 0 |
| 25 previous | 150% | 350 / 12,713 | 20.625 | 17 / 1,018 | 1 |
| 25 new | 150% | 146 / 12,844 | 19.214 | 22 / 1,088 | 0 |
| 49 previous | 125% | 208 / 12,519 | 19.618 | 0 / 1,373 | 0 |
| 49 new | 125% | 144 / 12,757 | 20.156 | 0 / 1,196 | 3 |

Both accelerated tours had fewer late regular updates. The 125% peak
increased, one interrupted update lasted 32.526 ms, and the 150% tour
had more late Chance updates. The slowest uninterrupted regular updates
spent 8.03 ms and 8.82 ms respectively on routed actors. These costs
overlap other measurements in the [run data](MOVEMENT_COMPILER_RESULTS.json).

The standard stage 25 raster profile saw no tails in 25,767 builds.
A separate stage 25 survival input scenario exceeded the deadline at
17.329 ms before its legacy observer rejected a center attack at $9E00.
That observer only accepts $9010 and $9020. The expanded allocator also
uses private records beginning at $9E00. In a diagnostic replay that checked
both configured prefixes, all 34 admissions were in range. The 24,000-frame
run still exceeded the timing limit and did not reach the expected
stage transition. The survival test did not pass. Keep deployment blocked.

## Slot choice and firing

The last actor byte (IX+15) stores a phase. The firing routine at $2BB3
matches its low four bits to the real frame, with optional extra matches
controlled by the firing profile. Art and movement also use this byte.
A free-slot queue would still have to preserve the phase and processing
order to reproduce the existing behavior.

A separate read-only stage 27 trace counted 5,537 live combat updates
(state 7, ship $FF, depth 1, no nesting). These are instruction visits,
so repeated reads in a single search count separately.

| Operation | PC | Visits | Updates with visits | Most in one update |
|---|---|---:|---:|---:|
| Common slot read | $32E3 | 125 | 65 | 5 |
| Private slot read | $9A2C | 2,003 | 1,008 | 2 |
| Firing check | $2BB3 | 18,331 | 5,044 | 9 |
| Passed firing phase | $2BC6 | 1,583 | 1,439 | 2 |

Either slot search ran in 1,047 updates. This only covers center attack
admission. Passing the phase check still leaves the other shot rules.
The trace counts visits and does not measure the savings of a new allocator.

## Reproduction

Build with `./build.ps1 -SkipDeployment -SkipPackageChecks`. In a separate
worktree, cycle the triples (100,100,100), (150,175,150), (125,150,125)
through rows 5 to 15 of the Tuning sheet. Use columns C, E and F for
incoming speed, Chance extra speed and Chance spacing. Leave independent
speed and capacity unchanged. Rebuild there with the same flags.

Run `python tools/benchmark_native_speed.py --before <previous-accelerated-build>`
with the preceding source build's verification report and package.
Run `python tools/test_motion_clock.py` and
`python tools/test_random_formation_routes.py` in each tree. The accelerated replay used a 1,200-second subprocess timeout
in place of 600 seconds, with the same assertions. For frame
timings use `python tools/profile_motion_budget.py --stage 25 --beam-audit`
and repeat with stage 49, plus stage 27 for standard movement. For the
slot counts, add read taps at the listed PCs to the per-interrupt counters
in `tests/motion-budget.lua` and apply the live combat filter above.

The accelerated tours and final replay used separate builds with identical
main and sub CPU images. The results file retains the separate package
identities. These are emulator measurements. No deployment or physical
hardware testing was performed.
