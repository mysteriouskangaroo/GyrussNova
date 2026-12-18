# Progression tuning

Edit [GyrussNova-Tuning.xlsx](../GyrussNova-Tuning.xlsx). Its **Tuning** sheet
combines all twenty-one columns in one table, with one row per loop. Loop and
Boards stay visible while scrolling. Header notes, input hints and the
**Field guide** tab explain every setting, baseline and allowed value.

Save the workbook, then run `.\build.ps1 -SkipDeployment -SkipPackageChecks`. The build validates
all eleven rows and generates
[progression.json](../src/gyruss-nova/asm/progression.json) and assembly data.
The workbook is the editing source; JSON is a generated build input.
Markdown retains the implementation notes and historical measurements.

All percentages use **100% as the baseline**, relative to the native stage or
Nova behavior explained below. Enter `125` for 125%, rather than `1.25`.

A loop visits Neptune, Uranus, Saturn, Jupiter, Mars and Earth. Each planet
has three combat boards and one chance stage: 24 boards per loop. The native
eight-bit overall-board counter wraps after board256 and selects loop1 again.
Cabinet DIP difficulty continues to work independently.

- **Loop / Boards:** The overall boards using this row, including chance stages.
- **Entry %:** Rate of complete native formation updates. 150 runs the same
  movement steps, route timers, turns and within-group launch delays in two
  thirds of the time. Formation paths and relative layouts keep their native
  size. Applies to regular and chance entry actors, including secondary streams.
- **Enemy %:** Rate of complete native updates for independently moving
  actors, including their movement, turns and state timers. Native difficulty
  still selects the underlying movement vector. 150 traverses those steps
  50% faster without increasing step length or the area of the route. This
  does not speed up the player's ship, bullets or global hazard schedules.
- **Fire %:** Opportunities to attempt enemy fire relative to current Nova.
  Nova100 already adds25% to the original eligibility schedule. Cooldowns,
  radius, DIP/stage windows, population and bullet ceilings still apply; actual
  bullet counts need not rise by exactly the listed percentage. Bullet travel
  speed and the existing aiming spread are separate. Chance enemies never fire.
- **Bonus %:** Chance-stage route/movement clock relative to stock.125 performs
  five native ticks over four frames;150 performs six;175 performs seven.
  This **multiplies Entry %**. For example, loop3's150 entry and175 bonus give
  262.5% of the native update rate along the same route.
- **Formation spacing %:** Launch delays for enemies in regular formations,
  including secondary streams. 100 keeps native gaps; 125, 150 and 200 spread
  successive enemies farther apart along the same route. This changes launch
  timing, not path size or travel speed. Wider spacing can lengthen a group.
- **Bonus spacing %:** The same launch-delay control for chance stages,
  independent of regular formations. Supported presets: 100, 125, 150 and 200.
  For either control, the stored delay is
  `min(255, floor(native_delay * percentage / 100))`. Native zero delays stay
  zero, so enemies launched together remain together. Rounding can leave very
  short delays unchanged. Entry/Bonus movement clocks still determine how
  quickly these logical delay ticks pass; use 100% speeds to tune spacing alone.
- **Center max:** Ceiling0..12 on ordinary attackers admitted from parked center
  enemies.0 blocks new releases. Legacy13 is accepted but compiles to12. These
  attackers share ten native and two private records with entries and orbs.
  The thirteenth physical record is reserved for the independent asteroid.
  Existing ownership/release rules can keep actual numbers lower.
- **Entry max: 3 / 2 / 1 warps:** Maximum simultaneous ordinary center
  attackers while entry groups remain, separately for each combat wave.
  **0** blocks new center attackers; **2** allows up to two at once, with
  replacements after their records become free. This is not a lifetime total
  of two launches. The effective cap is the smaller of this value and Center
  max. Once all entry groups have launched (`9601=0`), Center max applies.
  Existing attackers finish normally. Formation members, orbs, the asteroid
  and bullets are not new center attackers. Chance stages have no center releases.
- **Bullets max:** Ceiling0..10 on live enemy bullets;0 disables new enemy
  shots. Native stage/population limits may allow fewer. Player shots and
  bullet travel speed are unchanged; chance enemies never shoot.

- **Random formations:** `No` keeps that planet's ordered groups. `Yes`
  chooses each incoming group independently: ten distinct regular route types,
  or the separate native chance-stage source pool. Repeats are allowed. Loop1
  starts at No; loops2..11 at Yes. This is separate from the sixteen entrance
  positions and clockwise/counterclockwise policy, which remain active on every
  loop. Chance stages keep their own scoring and never fire.

The workbook's eleven rows are applied exactly; the build infers no additional
progression for later loops. Change the values there to author a new ramp.

## Spacing trial starting point

The spacing update sets **Entry %, Enemy %, Bonus % and Shot speed max % to
100 on all eleven loops**. Both spacing settings also start at 100. Other
settings retain the saved workbook values. Change **Formation spacing %** in
column U for regular waves, and **Bonus spacing %** in column G for chance
stages. For example, leave Entry/Enemy/Bonus at 100 and try 150 in either
spacing column. Save and rebuild before launching.

This is a launch-delay setting, not an exact pixel-distance constraint on a
curved path. It adds no movement subticks, sprites or collision passes.
The current expanded engine retains its documented timing/deployment block;
a successful spacing build does not establish original-hardware timing safety.
See [FORMATION_SPACING.md](FORMATION_SPACING.md) for implementation and tests.

## Editing

Shot and hazard controls are also per loop. **Shot speed max %** is relative
to that stage's original radial bullet speed: 100 removes speed randomization;
133 samples from stock through at most 133%. Supported integers are 100..150.
Fixed-point rounding can leave the fastest sample slightly below the cap.

**Shot spread max %** uses stock aiming at 100%, including the original
current-position/lead selection. Above 100%, each shot gets a random signed
offset of at most `(percentage-100)%` of the original stage firing half-cone.
For example, 150 adds up to half that native angle to either side. Supported
integers are 100..200. This replaces Nova's former fixed left/center/right
lanes; it is not a percentage of the old 30-degree Nova fan.

**Asteroid min/max s** and **Beam min/max s** choose the next start-to-start
interval at actual appearance. `stock` in both cells preserves original
timers. A new regular stage also chooses its initial wait. A busy object pool,
an active hazard or another native eligibility gate can delay an appearance;
the timer never forces allocation. Chance stages retain their original rules.
The native one-byte clocks limit asteroid waits to 4.2075 seconds and beam
waits to 8.415 seconds. Values are rounded to the nearest native tick: one
game frame for asteroids, two for beams. Countdown pauses outside the native
combat timer path, including READY/travel. Stage/turn cleanup resets the new
schedule; a same-stage death retains the native timer behavior.

**Beam width max %** is endpoint distance relative to stock, at the same
radius. 100 retains the original width; higher values randomly select a
width from stock up to the cap. Supported integers are 100..200. Selection
uses whole angular units, so the cap is rounded down to a realizable width.
The same selection drives both endpoint angles and the eight sweep phases;
collision continues to follow those positions. No extra sprites are added.

The initial workbook retains the previous 133% shot-speed cap, stock aiming
and width, and native hazard timing. These are starting values you can edit.

The JSON keys are `enemy_shot_speed_max_percent`,
`enemy_shot_spread_max_percent`, `asteroid_interval_min_seconds`,
`asteroid_interval_max_seconds`, `beam_interval_min_seconds`,
`beam_interval_max_seconds` and `beam_width_max_percent`. Generated JSON uses `null` for
each `stock` interval cell. Both ends must be stock or both must be numbers.

Format4 packs density and encounter settings into the existing 132-byte
table: eleven ten-byte rows, fourteen native/private prefix bytes, six packed launch-spacing
bytes and two padding bytes. It replaces the older four three-byte policies per loop.
Source-built code
at shared A720..A7EF and main 9680..977F implements the controls. Boot requests
1,2,4,5,6,3 load it on the original CPUs; the final request restores A600.
Physical FD84..FF53 holds the new raw Z80 source; FF54..FFEF (156 bytes)
retains the original FEE8 diagnostic sum and unchanged vectors. The settings
do not increase the 13 moving slots or 10 enemy-shot pool. The previously
recorded timing/deployment restriction remains in force.

Use the workbook's blue-numbered cells to change settings. Presets have
drop-down lists; numeric settings have limits. For either hazard, enter `stock`
in both interval cells or positive seconds in both, with minimum <= maximum.
Build-time validation also checks pasted values, formulas and paired ranges;
invalid edits never replace the generated JSON. Keep the sheet name, headers,
eleven Loop identities and derived Boards ranges.

```powershell
.\build.ps1 -SkipDeployment -SkipPackageChecks
.\tools\Start-Mame.ps1
```

The build reads the saved workbook automatically; no import command or JSON
editing is needed. A saved workbook change invalidates the old package, so the
launcher requires a rebuild. The existing deployment block remains in force.

On another workstation, install the pinned spreadsheet support once with
`python -m pip install -r requirements.txt`. CI does this before source builds.
The dependency is already installed on this workstation.

The format4 configuration uses the same100% baseline throughout. Earlier
`formation_vector` / `enemy_vector` selectors and bonus increases0/50 are
superseded. The former boolean `center_attack_during_formations` is also
superseded by the three numeric entry caps. Values such as75 describe meaningful targets, but require another
reviewed implementation before the compiler accepts them.

## Runtime implementation

Scripts validate settings and emit compact data; board CPUs execute the
assembled controls. There is no emulator dependency or runtime script engine.
The clocks, chip capacities, sprite queues and13-mover/10-bullet pools stay the
same. Player movement, player shots, scores and sound/graphics chips are not
changed by this tuning implementation.

Eleven packed bytes at4122..412C select Entry (bits0-1), Enemy (2-3), Fire
(4-5) and Bonus (6-7). Native4171 still selects and copies the same15-byte
DIP/stage/phase record.4194 additionally caches `floor(9609/24)` in9B2D.
The native overall counter remains eight bits and player save/restore remains
unchanged. The former parameter record4122 exactly duplicated42CD; its two
pointer references still alias42CD.

New-stage READY setup prepares the profile without copying native parameters.
The regular4171 call later still copies the native record. Stage preparation
also refreshes spacing/caps for direct chance-stage selection.

Three stock parameter records had a zero native bullet allowance. Nova sets
only those fields to 4/8/8 so regular waves can shoot across progression; the
configured bullet cap and chance-stage veto still apply. See
[warning and firing fixes](WARNING_HAZARDS_AND_REGULAR_FIRE.md).

Boot expands all eight native vector tables into9C00..9DFF once, after the
helper bootstrap and before gameplay. These tables stay at their original
magnitudes. The native autonomous index0..17 selects120,140,150,160,170 or180
through44A2, preserving native progression and its cyclic reset.

Speed uses complete actor updates instead of scaled displacement. Fractional
clocks in retired actor bytes9E40..9E4B schedule one to three native updates
per real frame. Entry states0/1/4/6 use Entry%; independent states use Enemy%.
Chance actors use Entry% multiplied by Bonus%. Route segment timers, turn
decisions and pending launch delays advance with the movement they control.
Each actor is counted once per frame. Enemy firing is checked only on its
final update and uses the real frame number, keeping Fire% independent of
movement speed. The real9400 frame is restored after each actor.

Fire schedules retain the native four baseline opportunities per64 actor
frames and open extra phases over128 frames:

| Fire % | Eligible opportunities /128 frames | Relative to original Gyruss |
| ------ | --------------------------------- | --------------------------- |
|100 |10 |125% |
|110 |11 |137.5% |
|120 |12 |150% |
|130 |13 |162.5% |

Warning forecasts trace native geometric steps using the same fixed vector
tables. Speed changes traversal time rather than the predicted path or arrow
bearing. Bonus score display, awards, launch counts, planet travel and music
remain separate. See [geometry-preserving speed](GEOMETRY_PRESERVING_SPEED.md).

The compiler emits132 bytes: eleven ten-byte rows, a fourteen-byte native/private
prefix map and eight padding bytes. Each row packs the overall center cap,
three entry caps, bullet cap, spacing flag and seven encounter-control bytes.
Main assembly combines the overall and appropriate entry cap using the native
total-board phase and pending-entry count.
It caches native eligible slots/spacing at9EAD, private eligible slots at9EAE
and the bullet cap at9EAF. Bit6 of9EAD still selects125% chance launch waits.
The former boolean permission bit is no longer used.

Eligibility reserves one native slot, then up to two private slots, then
the remaining native slots. A cap of2 therefore permits9010 plus9E00, subject
to native ownership/timers. Entries or specials occupying either record can
reduce availability. Existing attackers outside a newly reduced prefix are
not evicted; changing caps dynamically within a board is not supported.
Killed actors retain their records through effects/awards, so replacement
requires the record to become free. No additional per-actor scan is added.

The two board CPUs load the132-byte table from raw DATA atFD00..FD83 in the
same physical Konami chip into9F1A..9F9D. Startup requests pages1,2,4,5,6,3; the
last page leaves runtime code at sharedA600..A6FF. The1232 helper bytes include
the added sharedA720..A7EF and main9680..977F code. All ROM chip sizes remain
unchanged. The table ends42 bytes below the
lowest previously observed NMI stack write9FC8; live tests must check stack
clearance and immutable-table ownership for this build as well.
Physical FF54..FFEF compensation retains the native16-bit FEE8 diagnostic sum;
main integrity loops, failure branches and native vectors remain enabled.
There is no replacement processor, extra memory, larger chip or emulator injection.

Speed increases retain native warning bearings and discrete origins.
The outer marker is centered at108px inside the sampled111..105px crossing
band; the actual111px ship orbit and40..44 gate test remain unchanged. Equivalent
combat/chance batches on Neptune and Uranus are globally rotated to their shared reference origins
before randomization. Their internal layout, routes and launch waits remain
unchanged. All48 types retain sixteen discrete origins, both directions and small
background cues. No warning adds a launch delay.

Formation direction remains separately authored: random entrances with a
counterclockwise primary sweep at2 warps, and random entrances/directions at
1 warp. See [FORMATION_DIRECTION.md](FORMATION_DIRECTION.md).

## Validation and playtesting

Build with `-SkipDeployment` while the capacity/timing experiment remains
blocked. Use `python tools/test_progression.py` for profile selection, native
parameter copying, native vector words, firing masks and spacing. Use
`python tools/test_motion_clock.py` for complete accelerated routes, pending
launches, independent actor states, all13 slots and real-frame firing. Use
`python tools/test_capacity.py` for admission, actual shot allocation, ownership,
collisions, both renderer banks, cleanup and cold/warm bootstrap checks.

The retained-fraction entrance-bin proof and packaged predictor/arrow fixtures
must continue to pass. Original-clock live/raster profiles must also cover the
active settings: faster traversal costs additional CPU updates. Configuration
tests alone do not establish accurate warnings or acceptable hardware timing.

The following older measurements describe the superseded vector-scaling
implementation, not the current movement clocks. Its package bindings are in
[RELATIVE_PROGRESSION_RESULTS.json](RELATIVE_PROGRESSION_RESULTS.json).
The13/10 experiment already exceeded the unchanged16.5000165ms NMI deadline;
this ramp also needs evaluation before any hardware deployment. A passing
build/boot does not override timing or warning-geometry failures.

The format4 shot/hazard controls are recorded in
[ENCOUNTER_TUNING_RESULTS.json](ENCOUNTER_TUNING_RESULTS.json). The new physical
fixtures pass15,642 checks, with103,121 capacity checks and138,142 progression
checks passing as well. The live table-data variant exercised84 asteroid and43
beam appearances, including varied endpoint widths and both aim directions.
Collision, score, death cleanup,40,000-frame idle and initials-return regressions
also pass. No sound or graphics chips changed.

These functional results do not clear the capacity experiment for hardware.
The15,000-frame default run peaks at18.764ms and records18 over-budget returns
and12 gameplay sprite tails; the short-interval/wide-beam fixture peaks at
19.133ms with39 over-budget returns. Both have zero resets, nested entries,
invalid shots/aims or writes into code/table storage. Deployment remains blocked.
Exact archive identities and the final rebuild's identical chip-image comparison
are recorded with the results; earlier reports retain their tested identities.

Historical native-profile and density-only evidence remains in
[PROGRESSION_VALIDATION.json](PROGRESSION_VALIDATION.json),
[BONUS_TIMING_VALIDATION.json](BONUS_TIMING_VALIDATION.json) and
[DENSITY_TUNING_RESULTS.json](DENSITY_TUNING_RESULTS.json). Those reports do not
validate this new percentage ramp.

## Numeric entry-cap results

These measurements precede the subsequent [death cleanup fix](DEATH_CLEANUP.md),
which retains the same progression settings and replaces the local test archive.

Source `4509b81c61a6`, archive `30956f0284b6`.
The expanded table and assembly are applied. All43 configuration/build/model
unit tests pass. Current-package fixtures pass85,712 capacity/ownership checks
(including1,584 renderer cases),138,142 progression checks,11,008 physical
origin/arrow cases and124 warning-cleanup cases. Cold and warm bootstrap tests
verify all132 data bytes; the warm test poisons the table before reset to prove
that startup reloads it.

Three15,000-frame original-clock difficulty8 live/raster runs observed zero
entry-cap violations, unexpected resets, invalid bullet samples/aims or writes
into helper code/the immutable table. No new center releases occurred during
3/2-warps entry. The1-warp runs reached two simultaneous center attackers and
continued to admit replacements:

| Start | Entry releases | Peak entry attackers | Peak NMI ms | Over-budget returns | Nested entries | Gameplay sprite tails |
| ----- | -------------- | -------------------- | ----------- | ------------------- | -------------- | --------------------- |
| Natural | 4 | 1 | 17.588 | 20 | 0 | 0 |
| Board7 | 17 | 2 | 18.576 | 4 | 1 | 0 |
| Board75 | 27 | 2 | 21.918 | 9 | 1 | 0 |

The unchanged deadline is16.5000165ms, so **hardware timing still fails** and
deployment/export remain blocked. Board75 includes the development jump's
initial preparation peak; it does not measure a clean natural stage transition.
Board7 also recorded13 native death-effect tails, counted separately from
gameplay clipping. The lowest observed stack write was9FCA,44 bytes above the
table's final byte9F9D. These tours are evidence for tested scenes, not a proof
of maximum stack depth or hardware safety.

Graphics/PROM chips match the previous source-built ramp; the installed MAME
archive was left unchanged. Use the current local build for playtesting:

```powershell
.\tools\Start-Mame.ps1 -Stage 7
```

Exact package/source bindings and raw measurements are in
[ENTRY_CAP_RESULTS.json](ENTRY_CAP_RESULTS.json), with the archive, assembled
source/chips and raw reports preserved under
`src/gyruss-nova/build/entry-cap-validation/4509b81c61a6/`.

## Previous applied-ramp results (before numeric entry caps)

Source `ed0be3b8a34f`, archive `7cd49b22567c`.
Assembly, native integrity checks and exact-package boot pass. The tuning suite
passes138,142 checks; capacity/ownership fixtures pass67,478 checks including
1,584 renderer cases.11,008 packaged predictor/arrow cases and124 cleanup
cases pass. The independent proof checks436,207,616 retained-fraction cases
across the four active Entry/Bonus pairs, with maximum arrow error29.055degrees.
All42 configuration/build/model unit tests pass.

Six15,000-frame original-clock difficulty8 runs have no unexpected resets,
invalid bullet speeds/aim targets or writes into either helper-code allocation.
They still fail hardware timing, and two scenarios exceed gameplay queue limits:

| Start | Peak NMI ms | Over-budget returns | Nested entries | Clipped gameplay pieces |
| ----- | ----------- | ------------------- | -------------- | ----------------------- |
| Natural | 17.856 | 109 | 3 | 0 |
| Board 25 | 21.224 | 86 | 1 | 13 |
| Board 49 | 21.074 | 211 | 1 | 0 |
| Board 73 | 21.071 | 15 | 0 | 0 |
| Board 97 | 18.890 | 216 | 1 | 122 |
| Board 253 | 18.101 | 191 | 4 | 0 |

The deadline is16.5000165ms. Selected-board runs include the development jump's
initial setup: their21ms first-board peak is not a clean normal stage-transition
measurement. Natural combat also overruns; this caveat does not remove the
hardware failure. Native death-effect tails (2 on Board25 and32 on Board253)
are separate from gameplay clipping. No decorative-star tails occurred.

Unchanged vector refreshes now cost about124microseconds, versus about1.2-1.4ms
when rebuilding an autonomous vector. A speed-mode change still takes about
10.2-10.4ms for the full set. Refresh caching does not repair the13/10 engine's
remaining frame/queue limits. Different legal RNG samples and subsequent play
mean these tours are not a controlled before/after performance comparison.

The exact package, source and raw reports are preserved under
`src/gyruss-nova/build/relative-progression-validation/ed0be3b8a34f/`.
The pre-cache candidate is retained under `build/before-vector-cache/` as
negative evidence. The installed MAME archive is unchanged. Deployment and
hardware export remain blocked; use the project launcher for local testing:

```powershell
.\tools\Start-Mame.ps1
.\tools\Start-Mame.ps1 -Stage 25
```

Run these from `C:\code\GyrussNova`. Board25 starts loop2;49 starts loop3;
73 starts loop4. F1 advances a board; Shift+F1 opens the existing stage selector.
The launch script checks the source/package binding and uses this local archive.

For later edits, geometry runners derive their active Entry/Bonus pairs from
JSON. `tools/Find-ProgressionWarningBins.ps1` fits a reviewable bearing/bin
proposal from the generated source-built path fixture; it never writes ROMs.
`python tools/record_relative_progression_validation.py` records matching local
reports and preserves the candidate without deploying it or approving hardware.

## Independent group selection

`random_formations` is a strict per-loop boolean generated from the workbook's
Yes/No column. Bit7 of row byte2 and cache9EAD controls selection; the low
nibble still holds the native slot prefix and bit6 still controls bonus spacing.
No table size or actor/bullet pool changes are required.

At queue preparation, the engine samples the native RNG for a type, then samples
again for entrance rotation/direction. It uses fixed-work multiply mapping,
without rejection loops. Regular representatives are catalog0,4,8,9,12,13,16,
18,20,21; their ten warning symbols identify the selected route. Chance selection
uses catalog24..47. A sampled type can repeat; the engine does not enforce a bag.

Random regular groups contain nine enemies each, preserving36 identities across
four groups. The ten-record Neptune source supplies the first nine records;
its paired second stream still begins at index5. Chance groups remain ten,
forty total. Survival overrides the released count to six, preserving12 seeded
plus24 incoming enemies. With the policy off, native source counts are retained.

The chosen catalog ID lives in9B2F, separate from the virtual actor's native
state at9B2E. The queued source pointer9B0C is retained until release; the
forecast reads the source count from that saved pointer. Preview never allocates
actors or changes91FE; release reuses the saved pointer, normalizes the count,
and clears the queue. Each primary actor captures its source vector index in
+04 at initialization, so preparing a different next route cannot alter an
already moving group. The same field is initialized in the virtual actor.
Settling/return states4..6
use the native wave vector because4001 reuses+04 for target angles.
Secondary streams retain9477; special/orb identities retain the native wave
selector. Chance retains the native bonus vector/clock.

Boot page6 now carries256 source-built bytes instead of154, ending at977F in
existing main work RAM. Canonical disassembly has no direct references into
971A..977F. Native actor scans end below9400, player saves remain9620..965F,
and cold57DC clears9000..97FF before helpers are loaded. Death/turn/stage paths
do not clear this code. The extended payload occupies physicalFE54..FF53;
FF54..FFEF remains diagnostic compensation. The build explicitly fails if a
future source sum cannot fit that156-byte compensation range. Cold/warm loader
and postboot-write tests remain necessary for each candidate. All native
integrity algorithms and populated chip capacities are unchanged.
