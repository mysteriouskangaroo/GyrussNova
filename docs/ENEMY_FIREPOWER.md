# Enemy firepower v1

This documents the initial firepower change. The current variation also uses
[coordinated spread](COORDINATED_SPREAD.md), which replaces movement-lead
targeting with three aim lanes around the current ship position. The v1
validation record below is historical; it does not describe the new spread.

Requested behavior: 25% more enemy fire relative to each difficulty's original
behavior, a wider existing firing range, and randomized bullet speeds from
100% to 125%. Scoring, sound, player shooting and enemy routes are unchanged.

## What changes

The native firing gate gives each enemy four opportunities per 64 frame-counter
values. Nova retains those four and adds one, at every difficulty. This is an
exact 25% increase in eligible opportunities, not a guarantee of 25% more
successful launches: native window, cooldown, distance, player-state and slot
gates still apply. A wider cone and shorter bullet lifetimes also affect actual
shot counts. Difficulty retains its original relative windows and cooldowns.

The cone half-width becomes `w + floor(w/4)`. For example, 24 angular units
becomes 30; 26 becomes 32. An angular unit is 1/256 turn. This lets enemies
launch from a wider range of angles around the existing player/lead target.
It does not create new simultaneous multi-bullet fans. Native enemy shots are
individually allocated, and successive shots can look like a fan.

Each launch subtracts a nonnegative jitter value from the signed native radial
velocity. Magnitudes remain between 100% and 125% of the selected stage value;
integer precision means the upper endpoint is usually just below 125%.
Angular turning parameters stay native, so faster radial travel also changes
where a curving shot meets the player's orbit. There is no continuous homing.
Current-position versus movement-lead targeting remains native.

The jitter source is the Z80 refresh register, sampled with `LD A,R` and masked
to seven bits. This varies with instruction history and does not consume the
enemy-route random state. It is deterministic history-based variation, not
independent uniform randomness or hardware entropy. Rejection sampling limits
the accepted delta to `0..127-floor(low_velocity_byte/4)`. All 18 native stage
velocities are within `FE00..FE67`; the build rejects unsupported values.
Five refresh increments per retry bound rejection to at most six iterations.

## ROM, RAM and protection evidence

Only the named variation changes behavior. The canonical firing span was
converted from byte declarations to commented, reassemblable Z80 instructions
without changing its source-built bytes. Both Ghidra projects are imported
from assembled output; tree-specific annotation TSVs reproduce the comments.

Nova replaces `2BB3..2D19` in place. The two embedded 15-byte parameter records
at `2C37` and `2C46` retain their addresses and bytes. No new ROM or RAM is
allocated. The eight existing logical bullet records at `9330..93A0` and their
`9918` output shadows remain the limits, including lower population/stage caps.
The Konami-1, graphics and sound images are unchanged by this feature.

Space comes from compacting the gate and omitting unused initialization writes
to bullet fields `+01/+02`. The update at `2190`, transition cleanup at `39B1`,
and collision path `5921 -> 5B79` do not consume those fields. Position shadows,
radial fraction `+03`, velocity `+07/+08`, angular stepping `+04`, and counters
`+05/+06/+09/+0A` retain their native roles. Slot-search alternate-register-bank
conventions and saved IX/IY handling are preserved.

The target angle is cached in AF-prime after successful allocation. No firing
caller holds live AF-prime across this call. The separate renderer loop
`4E77..4E8A` owns its AF-prime use; NMI entry/exit saves and restores AF-prime.
The eligibility and trajectory target therefore agree without another lookup.

At `5FAF`, the original `LD A,(9444)` immediately loses its result to
`LD A,5A`. Nova reads immutable low ROM at `009A` instead, using operand bytes
to balance the complete main-program sum. Instruction timing and flags are
unchanged. A build guard confines this discarded read to `0000..00FF` and
preserves the following instruction. The native checksum algorithms and all
failure paths remain enabled, including the delayed round-end reset check.
All existing additive, XOR and sum-derived state constraints still pass.

## Reproduce validation

```powershell
./src/originals/asm/build.ps1
./src/gyruss-nova/asm/build.ps1 -SkipDeployment
python -m unittest discover -s tests -p 'test_*.py' -v
python tools/test_enemy_fire.py
python tools/test_firepower_gameplay.py
```

The isolated firing test executes actual packaged Z80 code using mapped-RAM
fixtures only in the test process. Each tree runs 8,927 cases: all eight
difficulties, phase schedules, cone edges, all 18 speed-table entries, full-pool
and population caps, and the native straight-shot cooldown exception. Native
counts are 64 launches per difficulty over the combined phase cases; Nova
counts are 80. The final report records source/archive identities and observed
helper timing. Fixture tests are not live gameplay or board timing proof.

The real-input gameplay test runs canonical and Nova packages at difficulties
1, 5 and 8 for at least 15,000 frames each (up to 24,000 to complete the first
challenge), using only coin/start/joystick/fire and the native 255-lives DIP.
It requires multiple wave clears, the first challenge
wave's exit (at least four clears), player deaths, round-integrity returns,
no unexpected reset, bounded launch speeds and the existing pool limit.
It measures complete observed NMI
service time through `0103..01A8` against the frame period. Other effects also
reuse the pool; speed assertions specifically observe the edited launch path.
The generated reports remain under each source tree's ignored `build/`.
The test waits for the native checksum return as well as the stage advance;
these occur on separate state-machine paths. A clear by itself is insufficient.

These scenarios do not exhaust every scene, normal life limit, two-player
transition, collision outcome or physical I/O timing. Observed NMI maxima are
scenario evidence, not a mathematical worst-case bound. Interactive gameplay
and original-board timing/chip review remain required before hardware use.

## Recorded result

The orbit-warning cleanup work also reduces shot-initialization cost without
changing firing rules. At2C55, stack exchanges save the same actor IX/IY while
installing bullet pointers. The original enemy angle remains in B through the
speed sampler, so trajectory setup reuses it instead of reloading indexed RAM.
The accepted-target observer remains at2CB5. In both slope divisions, E is zero:
subtracting DE changes only H. Byte subtraction with a B quotient preserves L,
the final failed-subtraction remainder, quotient-plus-one and all consumed shot
fields. Subsequent code replaces the scratch accumulator and B before use.
This saves11 T-states per subtraction and preserves the return-bank convention.

`python tools/test_shot_arithmetic.py` executes4,096 complete initializers in
each source-built prior/current package against independent arithmetic. It
checks position, fractions, turn, both slope copies, unwritten fields, actor
pointers, stack and travel-speed bounds. Individual refresh-sampled velocities
may differ after instruction timing changes. Dense real gameplay still has to
pass the unchanged interrupt deadline; fixtures alone cannot establish that.

[Validation record](ENEMY_FIREPOWER_VALIDATION.json): 24 source-only tests and
8,927 machine-code fixture cases per tree pass. All six real-input scenarios
complete four waves and at least three round-integrity returns, with no reset,
invalid launch speed or pool overflow. Nova runs finish at frames15,000,
17,169 and16,009 for difficulties1,5,8. The maximum observed NMI service time
is16.002ms against the nominal16.5ms frame period; this is the same measured
maximum as canonical, including shared-memory waits and attract/startup work.

The final normal build deployed the archive to the configured MAME ROM folder.
All22 file contents and directory paths match the retained tested candidate,
and the exact installed archive passes its loaded-chip/startup/input smoke
checks. The original backup is retained. Scoring and sound remain unchanged.
