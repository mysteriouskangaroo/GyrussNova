# Formation warning schedule

## Current capped warning lifetime

Show the next formation's complete indicator when the outgoing group's
second-to-last enemy appears (or as soon as its queued geometry is ready after
that event). Regular and chance stages share this rule. An opening queue has no
previous group and can publish immediately. A rapid clear remains immediately
eligible; it never adds a launch wait.

The first draw gives the symbol and arrow one shared timer of 240 gameplay
updates. At 60.606 Hz that lasts 3.96 seconds. The four-second limit allows
at most 242 displayed frames, leaving two frames for missed updates. The
gameplay observer counts actual video frames separately from updates. Longer
stalls can stretch a software timer, so repeat the measurement after changes
to CPU load.

Allocation clears the queue flag while ships can still be counting down.
The indicator stays visible during that wait. The first ship removes it at
`0461` just before its route starts.

All cells disappear together at expiry or earlier when the next formation
appears, the player dies, READY starts or the mode changes. Movement,
spacing and appearance sound keep their normal timing.

Expiry clears artwork only. It retains the queued formation pointer, rotation,
direction and geometry, and remembers that this warning was already shown.
Waiting for a lingering enemy cannot reroll or redisplay the same warning.
This removes the need to forecast whether the player will kill the formation.

The counter at `9E98` tracks ships that have yet to appear. A completed
forecast (`9B0E=3`) becomes eligible at `9E98<=1`. Publication sets `9B0E=2`
and `1F08` loads 240 into `9B2C`. The routine at `5552` decrements the timer
only while `9B03` owns visible cells. At zero it calls the artwork eraser
at `56EF`, retaining the published state and queue flag at `9B02`.
The clear-bonus hook at `55FE` plays its sound without restarting the timer.
The launch routine at `3530` ignores both the timer and warning readiness. No new RAM, physical
chips, sprite actors or per-frame actor scans are needed.

## Previous three-second timing check

The [24-stage MAME run](WARNING_THREE_SECOND_RESULTS.json) covered 100
releases and all 48 formation definitions with firing disabled. The longest
warning lasted 180 video frames (2.97 seconds). The timer expired 44 times.
The longest main update took 16.479 ms against the 16.500 ms deadline.
The run recorded no nested interrupts or resets.

The run failed its separate arrow direction check. Five Earth readings on
routes 20 and 22 exceeded the 30 degree limit, with a peak of 31.031 degrees.
The timing change leaves the arrow data and the direction tolerance intact.
The deployment block remains in force.

Focused MAME checks passed for warning expiry and early release, overlay
cleanup, launch timing, death and READY, and object capacity. To repeat
the timing run after building, use
`python tools/test_formation_warning_gameplay.py --walk --no-fire`.

## Previous 100-update schedule and validation

The previous schedule used 100 updates and a 151-frame limit. An earlier
151-update trial reached 207 actual video frames because busy scenes skipped
main-CPU updates; it is preserved under
`src/gyruss-nova/build/warning-lifetime-validation/3e77b49d3243/`. The shorter
counter addresses visible duration without relaxing any hardware deadline.
Its screen-frame bound must be checked again if CPU load changes; it is not
an independent hardware clock or proof of timing safety on a physical board.

Evidence and remaining acceptance limits for the 100-update build are in
`WARNING_LIFETIME_RESULTS.json`. The older schedules below are historical.

The41,027-frame no-fire tour completed24 stages and all48 definitions, including
104 native releases and125 lifetime expiries. Its longest observed visible cue
was139 screen frames(about2.29s); no warning/geometry/ownership/reset errors were
reported. All145 origin and direction checks passed with zero origin offset
and28.509deg maximum direction error. The focused lifetime/fire/hazard suite
passed6,479 checks; cleanup passed126 cases; capacity passed144,844 checks;
all five native allocation clock-state probes passed. Fast-clear fixtures remove
the cue before expiry, and expired queues retain their exact choice without
republishing. Both declared death/READY scenarios erase all cells on the first
NMI and resume play with no functional errors.

Full acceptance still fails: the tour peaked17.949ms against16.500ms and recorded
one nested NMI. Death/READY scenarios peaked17.202ms. The hardware deadline was
not relaxed. The shorter lifetime is an empirical duration bound for this tour,
not a timing repair or an independent hardware clock. The build remains local;
routine package smoke was skipped as requested and the installed archive was
not overwritten.

## Historical overlapping warning policy

The user rejected the post-retirement pause described below. Previews now
overlap the outgoing formation. The native dispatcher is restored exactly;
warnings never add a launch wait. Approximately two seconds is the target lead,
not a hard minimum that can interrupt game flow.

0464 initializes a separate unappeared-member count9E98. The final0461 appearance
arms a121-tick forward delay; the same-frame tail consumes one tick, then the
regular cue publishes120 video frames later. This is60 frames(~0.99s) later than
the half-second trim and90 frames later than the initial overlapping build.
The user still found the cue too long after missing the final enemy. Publication
moves later without changing launch cadence. Rapid-clear and short chance-stage previews
retain their timing.1F02 freezes regular publication
withFE until that last appearance. Chance groups instead preview as soon as
queued geometry is ready, during their launch train: their routes are too short
to wait until after their final member. First-stage queues reset interrupted
clocks. Both streams publish together. Rapid clears publish alongside the bonus.

This is not an exact retirement forecast: native routes and busy slots can
extend the visible duration, while short chance groups can give a shorter lead.
Off-screen approaches keep their native travel time. No path, launch spacing or
appearance sound changes. The separate idle pause and residual hold are removed.

The native single/paired collision setups, CAP_CLEAN and resident paddingA6FA
are restored. There is no added collision work, actor scan, bootstrap storage or
physical capacity. The paired-overlay cleanup fix remains in place.

The initial overlapping build's evidence is recorded in `WARNING_OVERLAP_RESULTS.json`;
the half-second regular-preview trim is recorded in `WARNING_TRIM_RESULTS.json`.
The subsequent extra-second trim is recorded in `WARNING_TRIM_SECOND_RESULTS.json`.

In that initial overlapping build, the native dispatcher releases immediately for warning clocks0,42,121,
FE andFF. The preserved post-retirement build releases none of those five
declared fixtures, providing a negative control for the removed pause.
Cleanup, capacity, hovering/routed collisions, asteroid shot blocking and
hazard/fire fixtures pass against the rebuilt archive.

The44,450-frame no-fire tour completed24 stages,48 definitions and112 releases.
Observed leads ranged95..483 frames (about1.57..7.97 seconds), so this build does
not promise a uniform two-second preview. It reported no overlap failures,
resets, unowned warning accesses or origin offsets. Its error list is capped at12;
full acceptance fails with two arrow errors(30.63/30.96deg against30), missing
tracked-leader retries,17.509ms peak NMI work and two nested NMIs. Both declared
death/READY scenarios erase all four warning cells on the first NMI and resume
play, but also fail the16.500ms deadline at17.204ms. No tolerance is relaxed.
The hardware/deployment block remains; the installed MAME archive is untouched.

## Historical post-retirement window

Normal transitions show the complete cue for121 video frames (~1.997 seconds)
before releasing the next formation. The user approved this normal wait while
keeping faster chaining after a clear. Regular, survival and chance stages share
the same real-video clock. This supersedes the historical policy below, which
produced varying warning durations even without kills.

`3530` checks the existing902E cohort barrier first. Once the slots retire,
`1EF3` waits for complete foreground geometry, publishes every stream together,
and sets9B2C=121. One NMI-tail tick advances the entire overlay. At zero,0468
resumes native allocation at353D. No clock starts while retirement or geometry
is pending. With no queued next group, native post-fourth-group dispatch proceeds
immediately. Per-member launch spacing and the release sound at5CA6 are retained.
The window ends at native group release; any off-screen approach keeps its own
native travel time before the first visible pixels.

`2A84 ->55FE` sets9B2C=FF. A pending cue publishes at the bonus refresh without
starting a normal wait; an already visible cue bypasses its remaining wait.
FF survives unfinished geometry. Existing explosion/score/slot-retirement delays
remain. Fresh queues clear the clock, including after death.0461 preserves IX
and erases only the appearing group's own cue; it no longer clocks future cues.
0464 retains the native kill count; the separate9E98 appearance count is retired.
Asteroid ownership remains independent; neither hazard resets an armed clock.

Live overlays capture newer native tile/color writes underneath, then repaint
every warning part together. Cancellation restores that latest underlay. This
prevents partial disappearance and blank83 retaining the gold artwork bank.
Overlapping streams still use distinct saved cells. Death/READY cancellation
retains priority over drawing.

Spacing remains1EA0..1EE4; warning helpers occupy1EE5..1F1B. Seven additional
unused ASCII credit metadata bytes are reclaimed; the native encoded text at
1F1C is intact. Identical private single/paired collision suffixes share9A9B,
freeing the former duplicate16 bytes at9AAB for the rapid-publication check.
Collision behavior, allocations, bootstrap size, populated chips and clocks
remain unchanged. The experimental engine's hardware timing block remains.

Current evidence is recorded in `WARNING_WINDOW_RESULTS.json`. Routine package
smoke remains skipped as requested; targeted MAME tests are recorded separately.

The52,303-frame no-fire tour completed24 stages and all48 catalog definitions:
100 native releases each followed exactly121 warning frames. It found no partial
overlay disappearance, missed origins, unowned warning accesses or resets.
All126 cleanup cases and6,436 hazard/window/fire checks passed. Capacity,
hovering/routed collisions and asteroid shot blocking also passed. Both declared
death/READY scenarios cleared all four cells on the first NMI and resumed play.

Full acceptance still fails: the tour measured17.438ms against16.500ms, with
two nested NMIs, and retained three Earth arrow-direction misses at30.62..31.03
degrees against the unchanged30-degree limit. Ordinary play's20 releases also
measured121 frames with no functional errors, but its deadline check fails.
No direction tolerance or hardware deadline was relaxed. The build is preserved
under `src/gyruss-nova/build/warning-window-validation/cce756fda018/` and was not
deployed to the installed MAME archive or approved for physical hardware.

## Historical appearance-clock policy and evidence

The remaining description/results bind the superseded appearance-clock build.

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
