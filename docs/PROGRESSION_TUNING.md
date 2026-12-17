# Progression tuning

The table below is now applied to the game, including all five percentage
columns and the center, entry and bullet limits. The build configuration is
[progression.json](../src/gyruss-nova/asm/progression.json). All percentages
use **100% as the baseline**. Values are relative to the native stage or the
existing Nova behavior described below; they are not absolute vector numbers.

A loop visits Neptune, Uranus, Saturn, Jupiter, Mars and Earth. Each planet
has three combat boards and one chance stage: 24 boards per loop. The native
eight-bit overall-board counter wraps after board256 and selects loop1 again.
Cabinet DIP difficulty continues to work independently.

- **Loop / Boards:** The overall boards using this row, including chance stages.
- **Entry %:** Angular and radial movement per entry update, relative to each
  planet's native formation vector. Applies to regular and chance formations,
  secondary streams and other native callers of the entry mover. Segment
  timers and regular launch waits retain their existing timing, so faster
  vectors can change the shape of a route as well as its traversal speed.
- **Enemy %:** Movement per update for independent attackers, relative to the
  current native difficulty index. Special objects calling the same autonomous
  mover also follow this vector. This does not scale every animation, turn,
  idle timer or special obstacle rule.
- **Fire %:** Opportunities to attempt enemy fire relative to current Nova.
  Nova100 already adds25% to the original eligibility schedule. Cooldowns,
  radius, DIP/stage windows, population and bullet ceilings still apply; actual
  bullet counts need not rise by exactly the listed percentage. Bullet travel
  speed and the existing aiming spread are separate. Chance enemies never fire.
- **Bonus %:** Chance-stage route/movement clock relative to stock.125 performs
  five native ticks over four frames;150 performs six;175 performs seven.
  This **multiplies Entry %**. For example, loop3's150 entry and175 bonus give
  about262.5% of stock displacement per frame, before fixed-point rounding.
- **Spacing %:** Wait between chance-stage launches relative to stock.125 adds
  `floor(native_wait/4)`;100 retains the native wait. Higher values spread
  successive launches farther apart. Regular launch spacing is unchanged.
- **Center max:** Ceiling0..13 on ordinary attackers admitted from the parked
  center enemies.0 blocks new releases. These attackers share the13 moving
  records with formation entries, orbs and the asteroid; this does not add13
  more enemies. Existing ownership/release rules can keep actual numbers lower.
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

The table is applied exactly: loop1 has Bonus125, loops2-4 increase movement
and firing, and loop5 returns Entry/Enemy/Fire to100. Center max remains13 and Bullets max10 throughout. Entry caps are0 for
3/2-warps boards and2 for1-warp boards, on every loop. No extra difficulty ramp is inferred for later loops.

| Loop | Boards  | Entry % | Enemy % | Fire % | Bonus % | Spacing % | Center max | Entry max: 3 warps | Entry max: 2 warps | Entry max: 1 warp | Bullets max |
| ---- | ------- | ------- | ------- | ------ | ------- | --------- | ---------- | ------------------ | ------------------ | ----------------- | ----------- |
| 1    | 1-24    | 100     | 100     | 100    | 125     | 100       | 13         | 0                  | 0                  | 2                 | 10          |
| 2    | 25-48   | 125     | 125     | 110    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 3    | 49-72   | 150     | 125     | 120    | 175     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 4    | 73-96   | 150     | 150     | 130    | 175     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 5    | 97-120  | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 6    | 121-144 | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 7    | 145-168 | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 8    | 169-192 | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 9    | 193-216 | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 10   | 217-240 | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |
| 11   | 241-256 | 100     | 100     | 100    | 150     | 125       | 13         | 0                  | 0                  | 2                 | 10          |

## Editing

Edit the JSON configuration and keep this reference synchronized. To apply
all eleven Markdown rows explicitly, run:

```powershell
python tools/progression.py --import-table
.\build.ps1 -SkipDeployment
```

The normal build reads JSON and generates the assembly data. Editing this
Markdown alone does not automatically change a build. Unsupported values fail
validation; the compiler never rounds a requested percentage to a preset.

| Table column | JSON field | Supported values |
| ------------ | ---------- | ---------------- |
| Entry % | `formation_speed_percent` |100,125,150 |
| Enemy % | `enemy_speed_percent` |100,125,150 |
| Fire % | `enemy_fire_percent` |100,110,120,130 |
| Bonus % | `bonus_speed_percent` |100,125,150,175 |
| Spacing % | `bonus_launch_spacing_percent` |100,125 |
| Center max | `center_attack_max` | Integer0..13 |
| Entry max: 3 / 2 / 1 warps | `center_attack_entry_max` with `3_warps`, `2_warps`, `1_warp` | Each integer0..13 |
| Bullets max | `enemy_bullet_max` | Integer0..10 |

```json
{
  "loop": 2,
  "formation_speed_percent": 125,
  "enemy_speed_percent": 125,
  "enemy_fire_percent": 110,
  "bonus_speed_percent": 150,
  "bonus_launch_spacing_percent": 125,
  "center_attack_max": 13,
  "center_attack_entry_max": {"3_warps": 0, "2_warps": 0, "1_warp": 2},
  "enemy_bullet_max": 10
}
```

The format3 configuration uses the same100% baseline throughout. Earlier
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

New-stage READY setup prepares the profile/vectors without copying native
parameters. The regular4171 call later still copies the native record and
refreshes the stage's autonomous vector. This avoids placing a full Entry
rebuild in the heavier first-combat initialization frame. Stage preparation
also refreshes spacing/caps for direct chance-stage selection.

Stage preparation expands the original positive vector quarters, adding
`floor(value/4)` for125% or `floor(value/2)` for150%, then constructing the
signed symmetric entries. Normal movement uses direct vector lookups without
per-actor percentage multiplication.9C40 remains native100 for player shots,
death particles and planet travel.9DC0 holds this stage's scaled autonomous
vector. Other valid entry vectors occupy the existing9C00..9DFF allocation.
9F18 caches the Entry/Enemy speed-mode nibble and9F19 the native enemy index.
Identical refreshes and resumes reuse the prepared vectors. A native-index
change rebuilds only the autonomous vector; a speed-mode change rebuilds the
complete set.
Boot prepares native vectors after the helper bootstrap, before gameplay.

The original native autonomous index0..17 still selects120,140,150,160,170
or180 vectors. Enemy125 multiplies that native choice, including an enemy
already at180. Native progression and its cyclic reset remain intact.

Fire schedules retain the native four baseline opportunities per64 actor
frames and open extra phases over128 frames:

| Fire % | Eligible opportunities /128 frames | Relative to original Gyruss |
| ------ | --------------------------------- | --------------------------- |
|100 |10 |125% |
|110 |11 |137.5% |
|120 |12 |150% |
|130 |13 |162.5% |

The same four-phase bonus predicate drives actual movement and warning
forecasts. Bonus125 adds a tick on phase0;150 on phases0/2;175 on0/1/2.
It advances route clocks as well as displacement. Bonus score display, awards,
launch counts, planet travel and music remain separate.

The density compiler emits132 bytes: four three-byte policies for each of
11 loops. The first three policies combine Center max with the corresponding
3/2/1-warps entry cap; the fourth uses Center max after entry. Main assembly
selects the policy from the native total-board phase and pending-entry count.
It caches native eligible slots/spacing at9EAD, private eligible slots at9EAE
and the bullet cap at9EAF. Bit6 of9EAD still selects125% chance launch waits.
The former boolean permission bit is no longer used.

Eligibility reserves one native slot, then up to three private slots, then
the remaining native slots. A cap of2 therefore permits9010 plus9E00, subject
to native ownership/timers. Entries or specials occupying either record can
reduce availability. Existing attackers outside a newly reduced prefix are
not evicted; changing caps dynamically within a board is not supported.
Killed actors retain their records through effects/awards, so replacement
requires the record to become free. No additional per-actor scan is added.

The two board CPUs load the132-byte table from raw DATA atFD00..FD83 in the
same physical Konami chip into9F1A..9F9D. Startup requests pages1,2,4,3; the
last page leaves runtime code at sharedA600..A6FF. The existing768 helper bytes
and all ROM chip sizes remain unchanged. The table ends42 bytes below the
lowest previously observed NMI stack write9FC8; live tests must check stack
clearance and immutable-table ownership for this build as well.
Physical FD84..FFEF compensation retains the native16-bit FEE8 diagnostic sum;
main integrity loops, failure branches and native vectors remain enabled.
There is no replacement processor, extra memory, larger chip or emulator injection.

Faster vectors require recalibrated warning bearings and discrete origins.
The outer marker is centered at108px inside the sampled111..105px crossing
band; the actual111px ship orbit and40..44 gate test remain unchanged. Equivalent
combat/chance batches on Neptune and Uranus are globally rotated to their shared reference origins
before randomization. Their internal layout, routes and launch waits remain
unchanged. All48 types retain four discrete origins, both directions and small
background cues. No warning adds a launch delay.

Formation direction remains separately authored: random entrances with a
counterclockwise primary sweep at2 warps, and random entrances/directions at
1 warp. See [FORMATION_DIRECTION.md](FORMATION_DIRECTION.md).

## Validation and playtesting

Build with `-SkipDeployment` while the capacity/timing experiment remains
blocked. Use `python tools/test_progression.py` for profile selection, native
parameter copying, all prepared vector words and cache paths, actual mover
calls, all bonus clock phases, firing masks and spacing. Use
`python tools/test_capacity.py` for admission, actual shot allocation, ownership,
collisions, both renderer banks, cleanup and cold/warm bootstrap checks.

Faster entry vectors change routes, so the retained-fraction entrance-bin proof,
packaged predictor/arrow fixtures and original-clock live/raster profiles must
also cover the active settings. Configuration tests alone do not establish
accurate warnings or acceptable hardware timing. Any new combination requires
its own geometry and timing review.

The previous percentage-ramp measurements and package bindings are recorded in
[RELATIVE_PROGRESSION_RESULTS.json](RELATIVE_PROGRESSION_RESULTS.json).
The13/10 experiment already exceeded the unchanged16.5000165ms NMI deadline;
this ramp also needs evaluation before any hardware deployment. A passing
build/boot does not override timing or warning-geometry failures.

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
