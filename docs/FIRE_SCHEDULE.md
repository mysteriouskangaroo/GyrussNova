# Enemy firing schedule

See [projectile creation and timing](PROJECTILE_TIMING.md) for the subsequent
launch optimizations and new combat tours.

Each enemy keeps its existing slot phase. Movement still visits the actor
in the original order, so a shot sees the same position, cooldown and
bullet pool as before. No per-frame list, extra RAM or workbook change
is required.

## Which work is due

The timing decision uses the low four bits of the real frame XOR the
actor phase at IX+15. A standard-speed actor can also use this result
to decide when to update its pose.

| Difference | Fire opportunity | Pose on regular entry |
|---|---|---|
| 0 | Always | Yes, after the shot |
| 4 | Depends on the profile and frame block | No |
| 8 | None | Yes |
| Other | None | No |

The three standard-speed callers at $2622, $267D and $26E9 share a
dispatcher at $0BC8. It can return immediately on 12 of 16 phases.
Returning enemies take a separate path at $275B because their pose
comes before the shot. They skip directly to movement when firing,
pose and steering are all idle.

Accelerated builds use $0BC8 for their multi-tick movement dispatcher.
They handle pose changes on the virtual movement clock, and check
shooting only on the last tick using the real frame. The standalone
gate at $2BB3 rejects 14 of 16 phases with a single mask. No shot
window, aim, speed, cooldown or allocation rule changed. Chance entry
still bypasses shooting, with the general veto retained as well.

For the optional phase, Python transposes the four existing masks into
eight minimum rates, one per 16-frame block. The two blocks that all
profiles allow return immediately. The remaining blocks compare the
packed rate directly. Each actor still gets 10, 11, 12 or 13 opportunities
per 128 real frames depending on the selected profile.

## Matched inputs

The schedule test uses an open firing window, centered target and a
free bullet slot. It checks the timing gate, actual launch and pose
separately across every profile, frame position and slot phase. The
standard test made 16,384 calls. The accelerated version added 512
intermediate ticks with the shot phase aligned. Each build and its
predecessor recorded 1,472 launches and 1,024 poses.

Mean time per call in microseconds on the emulated CPU, including the
shot and pose when due. Actor timings come from separate matched movement
fixtures. Rows overlap and should not be added.

| Work | Previous | New |
|---|---:|---:|
| Standard entry firing and pose | 130.87 | 107.25 |
| Standard standalone firing check | 70.32 | 65.55 |
| Standard straight actor update | 343.92 | 320.32 |
| Standard return to formation | 455.89 | 419.23 |
| Accelerated entry firing and pose | 144.54 | 139.11 |
| Accelerated standalone firing check | 83.99 | 78.57 |

The actor benchmark compares state, real firing phase and how often
the actor passes the timing gate. The [measurements](FIRE_SCHEDULE_RESULTS.json)
include other movement cases, including the small cost increase on
accelerated route endings.

## Standard workbook timing

The regular and Chance columns count uninterrupted updates against
the 16.5000165 ms deadline. There were no nested entries, unexpected
resets, invalid shot speeds or invalid aim targets.

| Start | Late regular / total | Worst regular ms | Late Chance / total | Shots |
|---|---:|---:|---:|---:|
| 25 | 0 / 12,272 | 15.946 | 0 / 1,828 | 246 |
| 27 | 0 / 12,178 | 16.329 | 0 / 1,922 | 255 |
| 49 | 2 / 12,052 | 16.950 | 0 / 2,046 | 265 |

The [previous standard tours](MOVEMENT_COMPILER.md) recorded no misses.
The new stage 49 tour failed the timing check. Both late updates were
on stage 51 with the beam active, at frames 4,778 and 4,783. They took
16.617 and 16.950 ms. The latter had seven movers and eight enemy bullets.
Enemy processing took 8.091 ms, including 2.346 ms inside the standalone
shot routine. The beam took 0.827 ms. These observations do not establish
that the beam caused the misses. The refresh register affects randomness,
so the encounters and shot totals can change after an instruction change.
Keep deployment blocked.

The separate real-input gameplay runs at difficulties 1, 5 and 8 passed
with 14 wave clears and 425 shots combined. The full timing tours above
use the standard workbook. The accelerated results cover matched fixtures.

## Reproduction

Build with `./build.ps1 -SkipDeployment -SkipPackageChecks`. Preserve
the previous source-built archive and verification report in a directory
before building the next version. Run the following in each build tree.

```powershell
python tools/test_fire_schedule.py --before <previous-build-directory>
python tools/benchmark_native_speed.py --before <previous-build-directory>
```

Use the [accelerated workbook settings](MOVEMENT_COMPILER.md) in a
separate copy. The accelerated scheduling and actor tests used two
packages with identical main and sub CPU images. Their separate
identities are in the measurements file.

For standard-speed tests run `python tools/test_hazard_warning_fire.py`,
`python tools/test_progression.py`, and
`python tools/test_firepower_gameplay.py --tree gyruss-nova`. Run
`python tools/profile_motion_budget.py --stage 25 --beam-audit` and
repeat with starting stages 27 and 49. The profiler's fire_attempt
measurement covers $2BB3 only. It excludes the new shared dispatcher.
Use the matched tests to measure the scheduling cost.

No deployment, package smoke test or hardware testing was performed.
