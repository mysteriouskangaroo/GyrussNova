# Formation warning schedule

The cue for the next group appears about one second after the final member of
the current group appears. A rapid formation clear advances publication to the
bonus-display frame. The existing kill animation, score display and slot
retirement still run. Missing enemies naturally gives more time to prepare;
clearing quickly chains groups sooner. Regular and chance stages use this rule.

Warnings never hold the next formation. The native `3530..353C` dispatcher is
restored byte for byte from the canonical source-built image. There is no
minimum warning hold and no added two-second launch gate. This implements the
user's final choice after considering a guaranteed two-second warning. Actual
warning lead time varies with kills, route completion, spacing and speed.

## Clock and ownership

`0464` initializes both the native formation kill count at `91FE` and a separate
unappeared-member count at `9E98`. Survival's reduced six-member initializer
uses the same helper. Each native `26CC ->0461` appearance decrements the latter
with saturation and restarts the real-video-frame clock. The NMI tail consumes
one initial tick; publication occurs60 subsequent video frames after the last
appearance, about0.99s at the original refresh rate. Delayed launches therefore
cannot accidentally publish a cue during a gap before the last member.

This clock follows native actor activation. Some outer paths start off screen;
their first visible pixels follow activation. It does not forecast a guaranteed
two seconds before the next group's first pixel. Neither actor speed nor an
asteroid/beam restarts the clock. Live video-frame observations were60..61
frames from final activation to publication; that boundary variation is about
16.5ms, separate from the known frame-budget failure. Forecast geometry must be complete before
publication. `2A84 ->55FE` advances a ready preview alongside the native
formation-clear bonus and preserves its original sound call.

A first appearance erases its own cue while preserving actor IX. Later members
cannot erase a queued cue for the next group. Existing tile/color ownership,
death, READY, stage and mode cancellation remain. The counter at `9E98` uses
one byte in a retired mover-view hole, outside the picture copy ending `9E97`.
Native stage/turn cleanup clears it. No extra per-frame actor scan is added.
Spacing occupies `1EA0..1EE4`; warning helpers use `1EE5..1F14`, all within the
already reclaimed staff-credit metadata. Chip sizes and clocks stay unchanged.

## Independent asteroid

The asteroid no longer borrows a formation slot or waits for a remaining-enemy
population. It uses its own interval and the existing native stage enable,
chance-stage veto, live-ship check and lethal collision. Its record is `9E20`
and view `9E90`. Native wave completion at `09BB`, positional sound and death
waiting follow that relocated owner. Beam admission is unchanged and never
gates this warning clock.

All ten native formation records remain available, including real ten-member
Neptune groups. Two private records (`9E00`, `9E10`) remain ordinary attackers;
the third belongs to the asteroid. Thus13 existing physical moving records
support12 ordinary movers plus a dedicated asteroid. Center max13 is still
accepted for old spreadsheets but compiles to12. Tuning values were preserved;
field explanations identify the effective ceiling. All three private pictures
still copy/render; ordinary dispatch and player-shot scans process only two.
Death waiting must still include all three. Enemy bullet capacity stays10.

## Verification

The results below bind the warning-only package. The subsequent
[native-speed optimization](NATIVE_SPEED_FAST_PATH.md) preserves these rules
and records its own exact package and regression results.

The bound fixture/live results are recorded in
[FORMATION_WARNING_SCHEDULE_RESULTS.json](FORMATION_WARNING_SCHEDULE_RESULTS.json).
The build uses `-SkipDeployment -SkipPackageChecks`: assembly, native integrity,
chip layout and complete archive membership are checked; routine package smoke
is omitted as requested. Targeted MAME fixtures are separate. The installed
MAME archive is unchanged. The expanded engine's known original-clock timing
failure still blocks deployment and physical-hardware release.

Functional checks passed:2,948 focused warning/hazard/fire assertions;144,844
pool/ownership checks including4,466 renderer cases;15,848 encounter-control
checks;208 spacing/geometry cases;342 projectile-motion cases with498 checks;
and20 configuration/workbook unit tests.

Two original-clock live profiles cover30,000 frames and40 formation releases
with no missing cues or resets, including asteroid and beam overlap. Their
visible-route lead ranges were111..261 and112..306 video frames. A separate
15,000-frame ordinary warning run covers23 releases with no functional errors,
no unowned warning RAM access, and live arrow error below19 degrees. Its lead
range was91..320 frames. This confirms readable previews without a forced wait;
it does not promise the same lead after every possible kill sequence.

Both native death/READY scenarios (normal and recolored warning tiles) erased
on the first NMI, reached READY and resumed without functional errors. They
still fail the hardware deadline at17.204ms. Regular profile single-NMI peaks
were17.747 and18.521ms; upper-loop full outer latency reached33.443ms with two
nested entries. The ordinary warning suite also fails its deadline at18.230ms.
Those failures are retained. Functional validation is not a hardware timing pass.
