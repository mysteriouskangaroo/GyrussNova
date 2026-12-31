# Gameplay tuning: what the spreadsheet changes

Edit [GyrussNova-Tuning.xlsx](../GyrussNova-Tuning.xlsx). The **Tuning** tab is
where you change stage settings. **Field guide** explains each column with a gameplay
example. Related controls sit together under colored group headings. Saved values are
preserved; column positions have changed. Older workbooks still import with
their original meanings.

## Time played and ending bonus

On **Time bonus**, set **B5** to a target in whole minutes (1 to 166) and
**B6** to points per full tenth of a second saved (0 to 9). Save and rebuild.
Zero points keeps the time display. Workbooks without this tab use the defaults
of 75 minutes and 5 points per full tenth.

Each player has a separate timer. It counts live combat and playable chance
stages. It pauses during READY, death animations, travel, bonus counting,
continue offers and the other player's turn. Continuing keeps the time.
Game over shows the score and elapsed time in hours, minutes, seconds and
hundredths. Only the third Earth finish pays the time bonus, once, alongside
25,000 points per reserve ship.

The board refreshes every 16.5 ms. Nova rounds the accumulated frame count
once to the nearest hundredth, with ties rounded up. The award is
`(max(0, 6000 * target_minutes - elapsed_hundredths) // 10) * points_per_tenth`.
Only complete tenths count. Saving 0.10 seconds earns 5 points at the default
rate, while saving 0.09 earns zero. Finishing in 01:00:00.00 earns 45,000 points.
Finishing in
01:15:00.00 or longer earns zero time points and still pays for reserve ships.

## Stage settings

| Columns | Gameplay group | Controls kept together |
| --- | --- | --- |
| A-B | Stages | Trip number and stage range |
| C-H | **Formations** | Incoming speed, combat gap, chance extra speed, chance gap, random group types and mixed chance stages |
| I-M | Ring attackers | Independent enemy speed, overall ring-attacker limit and the three during-entry limits |
| N-T | Enemy firing | Regular and formation pairs for frequency, bullet speed and aim, then a shared bullet limit |
| U-V | Asteroids | Minimum and maximum appearance waits |
| W-Y | Beams | Minimum and maximum appearance waits and endpoint gap |
| Z | Armor | Green armor chance per ship on first reaching the center |

**Green armor chance %** accepts whole numbers from 0 to 100. Each ordinary
ship gets one roll when it first settles in a ring or starts there. A roll of
50% gives each ship an even chance. The number of green ships can vary between
waves. At 0 all ships remain unarmored. At 100 every eligible ship turns green.

An armored ship starts bright green. The first hit turns it dark green and
the second restores its original color. Each hit earns 50 points while the ship
is parked or 100 while it is flying. All three hits in flight earn 300 points.
All three in the center earn 150. An armor hit plays a soft ping in the center
or a louder ting during a dive. The third hit destroys the ship as usual.
A paired volley counts as one hit. Ships keep their remaining armor
when diving and returning to the rings. Each player has separate armor
records. Formation entries, bonus targets and special enemies keep their usual
hit rules. A workbook from before this column was added imports with armor
disabled.

The three-hit change uses the existing main CPU chips `gyrussk.2` and
`gyrussk.3` and sprite lookup PROM `gyrussk.pr1`. Palette D uses green
with cyan highlights. Palette C uses the same green with navy shadows
to keep the full outline visible. The base colors in `gyrussk.pr3` are unchanged. The player ship
can briefly cycle through these shared palettes as well.

The build rounds intermediate chances to the nearest of 256 random outcomes.
The two endpoints are unconditional. The original eight-bit board counter
still determines the loop.

**Formation controls are now adjacent:** C = Incoming group speed %, D = Within
combat group: gap %, E = Chance-stage extra speed %, F = Within chance group:
gap %, G = Random incoming group types, H = Include enemy formations in chance stage. The Field guide follows the same order.

One row applies to a **trip through all six planets** (a **loop** in the code).
Each planet has three combat stages and a **chance stage**, the bonus round
where enemies do not shoot. That is 24 stages per trip. **Stage numbers** means
overall progress, including chance stages. Normal play uses the first three
rows and ends after the bonus on stage 72. Later rows remain available to
isolated counter tests. The developer selector stops at stage 72. The last tuning row starts
at stage 241 and remains active if a test wraps the counter at 256. The [combat rank](../GAME_RULES.md#nova-combat-rank)
rises independently to 17 and stays there. The three entry limits still follow
each planet's warp count.

A **formation/group** is a batch of enemies entering along a shared route.
**Parked rings** are the enemies waiting near the center; a **ring attacker**
is an enemy released from those rings. **3 WARPS / 2 WARPS / 1 WARP** identify
the combat stage shown on screen, not your trip number. **Original/stock**
means original Gyruss behavior for that stage and cabinet difficulty.

Enter `125` for 125%, not `1.25`. Percentages compare against the baseline
specified for that control; they are not pixel distances or points.

## Slowdown warnings in column titles

**[SLOWDOWN RISK >100%]** marks the three movement-rate controls for which
recorded tests show extra processing work and missed frame deadlines at
higher settings. The titles are marked in both Tuning and Field guide;
header notes give the reason and the evidence file.

| Column | Marked setting | Recorded evidence |
| --- | --- | --- |
| C | Incoming group speed % | Keep E and H at 100 throughout the workbook to use [single-pass formation movement](FORMATION_FLIGHT.md). A straight segment travels farther in one update. Some busy frames still exceed the deadline. |
| E | Chance-stage extra speed % | With incoming speed at 100%, chance peaks rose from 15.087 ms at 100% to 18.666 ms at 125% and 19.335 ms at 150%, exceeding the 16.500 ms budget. It multiplies incoming speed. See [measured speed ceiling](SPEED_BUDGET_CEILING.md#original-clock-trials). |
| H | Independent enemy speed % | Recorded regular peaks were 19.621 ms at 125% and 21.321 ms at 150%; reduced attacker/bullet admission still exceeded the budget. See [independent-enemy trials](INDEPENDENT_ENEMY_SPEED.md#attackers-and-spinning-orbs). |

Each measurement applies to the build linked in its row. Higher values can
cause slowdown under load.
Even 100% movement already misses some regular-combat deadlines in the
expanded engine; it is not a guaranteed safe setting.

The two **within-group gap** controls change launch waits without adding
movement updates. A larger gap can make the formation take longer to enter;
that deliberate pacing change is different from missed-frame slowdown.

More live attackers or bullets also cost processing time. Their spreadsheet
limits control admission and do not shorten the fixed scans, so the recorded
results do not establish a simple slowdown increase for each step of a cap.
Firing and hazard settings can change scene workload too. An unmarked column
has no independently established higher-value slowdown warning; it is not a
performance guarantee. See [what the limits can and cannot do](POOL_SPEED_BUDGET.md#what-the-spreadsheet-limits-can-and-cannot-do).

## Speed, space between enemies, and space between whole formations

These are three different things:

| What you want to change | Control | What you see |
| --- | --- | --- |
| How fast an incoming formation moves | C: **Incoming group speed % [SLOWDOWN RISK >100%]** | The same route and formation layout play out faster. 150% takes about two-thirds of the original time. Paths do not get larger. |
| How far apart successive enemies are within one formation | D: **Within combat group: gap %**, or F: **Within chance group: gap %** | A longer wait before the next member launches generally spreads that formation out along its route. 200% doubles an ordinary launch wait. It is not an exact pixel gap on a curved path. |
| The pause between one whole formation and the next | **No spreadsheet control currently**; native group-release rules | Warnings overlap the outgoing group and add no launch pause. Route progress, available slots, kills and off-screen approach affect the visible gap. About two seconds is a warning-preview target, not a guaranteed wait. |

For example, in **formation A: enemy 1, enemy 2, enemy 3**, the spreadsheet's
within-group gap changes the launch waits between those three enemies. The
transition to **formation B** follows separate release rules. Changing the gap
to 200 does **not** request twice as much time between whole formations. The
current warning preview overlaps play and never holds the next group back.

See [the current warning policy](FORMATION_WARNING_SCHEDULE.md#current-overlapping-warning-policy)
for the release rules. The visible empty space between groups is not a fixed
number of pixels: enemies keep moving, paths curve, and some approaches start
off screen. Wider within-group gaps can make a formation take longer to enter
and indirectly change when the next group becomes eligible.

**Speed and within-group gap interact.** The wait between launches counts down
on the movement clock. Suppose the original launch wait is 10 ticks:

| Incoming group speed % | Within combat group: gap % | Launch wait | Approximate time compared with the original wait |
| ---: | ---: | --- | --- |
| 100 | 100 | 10 ordinary-speed ticks | Same |
| 100 | 200 | 20 ordinary-speed ticks | Twice as long; enemies in the group are more spread out |
| 150 | 100 | 10 faster ticks | Two-thirds as long; the whole procession runs faster, keeping its original layout |
| 150 | 150 | 15 faster ticks | About the original time between launches, with faster-moving enemies |

These examples explain the controls; they are not your saved settings. Very
short waits round down, zero waits remain zero, and long waits stop at 255 ticks.

**Chance-stage speed has two multipliers.** Incoming group speed 125 and
Chance-stage extra speed 150 give `125 x 150 / 100 = 187.5%` of original
movement speed. That faster clock also consumes the chance group's launch
waits faster. The multiplier does not change music, points or planet travel.

## Every column, with examples

The old labels are shown in parentheses so existing notes still make sense.
All examples below are illustrative; edit the workbook to choose actual values.

### Stages

| Column and setting (old label) | What it changes | Example | Allowed values |
| --- | --- | --- | --- |
| A: **Trip through all planets** (Loop) | One trip through all six planets, with three combat stages and one chance stage per planet. Keep these row numbers. | Trip 1 covers stages 1-24; trip 2 covers stages 25-48. Each row controls that whole trip. | 1..11, each exactly once |
| B: **Stage numbers** (Boards) | The overall stage numbers that use this row. Filled in from the trip number; leave this column alone. | 25-48 means the settings take effect on stage 25 and stay in effect through stage 48. | Derived from Loop |

### Formations

| Column and setting (old label) | What it changes | Example | Allowed values |
| --- | --- | --- | --- |
| C: **Incoming group speed % [SLOWDOWN RISK >100%]** (Entry %) | How quickly enemies follow their entry formation paths. Higher values run the same movement, turns and launch countdowns faster, keeping the same path size. Also used on chance stages. | 150 runs a route in about two-thirds of its original time. It also shortens the time between launches unless you increase the gap setting. | 100,125,150 |
| D: **Within combat group: gap %** (Formation spacing %) | The wait between enemies launching within a regular combat group, including both streams of a split group. Higher values spread enemies along the same route and may make the group take longer to enter. | At Incoming group speed 100, 150 turns a 10-tick launch wait into 15 ticks. At Incoming 150, that 15-tick wait takes roughly the original real time. This spaces enemies within one group, not whole formations. | 100,125,150,200 |
| E: **Chance-stage extra speed % [SLOWDOWN RISK >100%]** (Bonus %) | An additional speed multiplier on the bonus (chance) stage, where enemies do not shoot. Multiply this by Incoming group speed to get the total chance-stage movement rate. | Incoming 125 with Chance 150 gives 187.5% of original movement speed. Set this to 100 to use Incoming group speed without an extra multiplier. | 100,125,150,175 |
| F: **Within chance group: gap %** (Bonus spacing %) | The wait between enemies launching within a chance-stage group. Higher values spread enemies out along the same path. The incoming/chance speed settings also affect how fast that wait counts down. | At 100% movement speeds, 200 doubles a 10-tick launch wait to 20 ticks. Zero waits stay zero; very long waits stop at 255 ticks. | 100,125,150,200 |
| G: **Random incoming group types** (Random formations) | Yes picks four different planets per wave, then a formation and direction for each. Death or a new wave resets the choices. This applies to combat and bonus waves. | Either Earth formation rules out both Earth shapes for the rest of the wave. No keeps the planet sequence and the fixed two-warps sweep. | Yes,No |
| H: **Include enemy formations in chance stage** | Allows regular formations on randomized bonus stages. | With G and H set to Yes, each planet except Earth has a 50% chance to use a regular formation. Earth keeps its bonus shapes. | Yes,No |

### Ring Attackers

| Column and setting (old label) | What it changes | Example | Allowed values |
| --- | --- | --- | --- |
| I: **Independent enemy speed % [SLOWDOWN RISK >100%]** (Enemy %) | How quickly enemies move and turn when they are outside the scripted incoming-group movement. The original difficulty setting still affects their underlying speed. | 150 runs the same movement updates 50% faster. It does not speed up your ship or enemy bullets. | 100,125,150 |
| J: **Attackers from rings: max** (Center max) | Limit on ordinary attackers released from the parked enemy rings. Applies after entry ends and also limits all three during-entry settings. It is a ceiling, not a requested enemy count; shared slots can mean fewer attackers. | 4 allows up to four ring attackers at once; 0 stops new ring attacks but incoming groups still move. 12 is the effective maximum; legacy 13 also means 12. The asteroid has its own reserved slot. | Integer 0..13 |
| K: **During entry: 3 warps max** (Entry max: 3 warps) | Limit on attackers leaving the parked rings while groups are still entering on a stage showing 3 WARPS. It does not limit the incoming group itself. Also limited by Attackers from rings: max. | 0 lets groups enter without new ring attacks. 2 permits up to two ring attackers at once, with replacements after they finish. | Integer 0..13 |
| L: **During entry: 2 warps max** (Entry max: 2 warps) | The same during-entry ring-attacker limit for a stage showing 2 WARPS. Existing attackers finish normally; incoming groups are not counted as ring attackers. | If this is 5 but Attackers from rings: max is 3, at most three ring attackers are allowed during entry. | Integer 0..13 |
| M: **During entry: 1 warp max** (Entry max: 1 warp) | The same during-entry ring-attacker limit for the 1 WARP/survival stage. When all entry groups have launched, the overall ring-attacker limit applies. | 2 allows two at once. If one finishes and its slot becomes free, another may launch; this does not mean only two attacks in the whole stage. | Integer 0..13 |

### Enemy Firing

| Column and setting (old label) | What it changes | Example | Allowed values |
| --- | --- | --- | --- |
| N **Regular firing frequency %** | Firing opportunities outside the incoming formation. | 110 gives 11 opportunities per 128 frames. | 100, 110, 120, 130 |
| O **Formation firing frequency %** | Firing opportunities along a formation path. | 100 gives 10 opportunities per 128 frames. | 100, 110, 120, 130 |
| P **Regular bullet speed: max %** | Maximum launch speed for independent ships, relative to original stage speed. | 150 allows up to 1.5 times the stage speed. | Integer 100..150 |
| Q **Formation bullet speed: max %** | Maximum launch speed for ships following an incoming formation. | 100 keeps the original speed for every formation bullet. | Integer 100..150 |
| R **Regular aim variation: max %** | Sideways scatter outside formation entry. | 100 keeps the original target. | Integer 100..200 |
| S **Formation aim variation: max %** | Sideways scatter on formation paths. | 125 allows scatter up to one quarter of the original firing half-angle. | Integer 100..200 |
| T **Enemy bullets on screen: max** | Simultaneous enemy bullets shared across both groups. | 0 prevents new enemy shots. | Integer 0..10 |

A ring attacker can use the regular settings while an incoming group is still
on screen. When a ship leaves its entry path it switches to the regular
settings for subsequent shots. Bullets already in flight keep their launch
speed. Cooldowns, position and the shared limit can prevent a shot even on
an eligible frame. Chance stages remain free of enemy fire.

### Asteroids

| Column and setting (old label) | What it changes | Example | Allowed values |
| --- | --- | --- | --- |
| U: **Asteroid wait: min seconds** (Asteroid min s) | Lower end of the random wait from one asteroid appearance to the next. A new combat stage also chooses an initial wait. Use stock in both asteroid cells for original timing. | Min 2 and max 3 choose a target wait of 2-3 combat seconds. This is measured from appearance to appearance, not from when the previous asteroid disappears. | stock, or seconds > 0 and <= 4.2075 |
| V: **Asteroid wait: max seconds** (Asteroid max s) | Upper end of the asteroid wait. Must be at least the minimum. Active hazards and other game rules can delay the actual appearance; READY and planet travel do not count as combat time. | Min 2 and max 2 target a fixed 2-second wait, rounded to a game tick. A busy game can delay it. Both cells stock restore original timing; the largest numeric wait is 4.2075 seconds. | stock, or seconds > 0 and <= 4.2075 |

### Beams

| Column and setting (old label) | What it changes | Example | Allowed values |
| --- | --- | --- | --- |
| W: **Beam wait: min seconds** (Beam min s) | Lower end of the random wait between beam-enemy appearances. A new combat stage also chooses an initial wait. Use stock in both beam cells for original timing. | Min 4 and max 6 choose a target wait of 4-6 combat seconds between appearances. A smaller pair asks for more frequent appearances when the game permits them. | stock, or seconds > 0 and <= 8.415 |
| X: **Beam wait: max seconds** (Beam max s) | Upper end of the beam wait. Must be at least the minimum. An active beam, occupied object slots or other game rules can delay the next appearance; the timer never forces a spawn. | Min 4 and max 4 target a fixed 4-second wait, rounded to two-frame ticks. Both cells stock restore original timing; the largest numeric wait is 8.415 seconds. | stock, or seconds > 0 and <= 8.415 |
| Y: **Beam endpoint gap: max %** (Beam width max %) | Maximum distance between the two beam endpoints, relative to the original gap. Each appearance randomly chooses a gap from original width up to this maximum. The sweep and collisions follow that width. | 100 keeps the original gap. 200 allows about twice the gap. At 250 the widest possible gap is about 248% because angles round down to whole steps. | Integer 100..250 |

## Try one change at a time

Save the starting workbook first. Use the same stage and cabinet difficulty
for comparisons, and rebuild after every saved change.

- **Spread out enemies within a combat formation:** leave C (Incoming group speed) at 100 and try D (Within combat group: gap) at 150, then 200. Use F separately for chance groups. This changes gaps within that formation; warnings add no pause between whole groups.
- **Make the incoming procession faster:** try C at 125 with its gap at 100. The route stays the same size and the procession takes less time. Leave E (Chance-stage extra speed) at 100 to avoid adding another multiplier on chance stages.
- **Reduce formation fire on trip 2.** Try N6 at 100 while keeping M6 at 110. Incoming ships lose one firing opportunity per 128 frames and independent attackers keep their usual rate.
- **Allow fewer enemy bullets at once.** Try S at 4. This cap applies across the two enemy groups.
- **Delay ring attacks until entry ends:** set J, K and L to 0. I still controls new ring attacks afterward. This does not stop incoming formations or their shooting.
- **Compare asteroid frequency:** T=2 and U=3 request a 2-3-second appearance interval. Both cells `stock` restore original timing. Game eligibility can make the actual wait longer.

Higher numbers do not all mean the same kind of difficulty. Faster bullets
reduce reaction time; a wider launch gap often gives more room; more aim
variation can cause a shot to miss your current position. Keep changes small
enough to tell which control caused the difference.

The Tuning sheet accepts three complete rows for trips 1 through 3 or all
eleven rows of the older layout. The game ends on board 72. With three rows,
the compiler repeats trip 3 in the eight unused ROM profiles. It leaves the
workbook unchanged. Partial rows and missing playable trips fail the build.
Builds validate all supplied rows and
generate [progression.json](../src/gyruss-nova/asm/progression.json) and assembly
data. JSON and the examples here are not separate settings to maintain. Save,
then run:

```powershell
.\build.ps1 -SkipDeployment -SkipPackageChecks
.\Start-Mame.ps1
```

The build is required even after changing workbook labels or formatting,
because the launcher checks the saved workbook against the local package.
The expanded engine's existing timing/deployment restriction remains; a build
pass does not approve arbitrary settings for physical hardware.

## Spacing trial starting point

The spacing update sets **Incoming group speed %, Independent enemy speed %, Chance-stage extra speed % and Enemy bullet speed: max % to
100 on all eleven loops**. Both spacing settings also start at 100. Other
settings retain the saved workbook values. Change **Within combat group: gap %** in
column D for regular waves, and **Within chance group: gap %** in column F for chance
stages. For example, leave movement speeds at 100 and try 150 in either
spacing column. Save and rebuild before launching.

This is a launch-delay setting, not an exact pixel-distance constraint on a
curved path. It adds no movement subticks, sprites or collision passes.
The current expanded engine retains its documented timing/deployment block;
a successful spacing build does not establish original-hardware timing safety.
See [FORMATION_SPACING.md](FORMATION_SPACING.md) for implementation and tests.

## Editing

The two firing frequency columns use the same presets. Older sheets with
one frequency or speed setting use it for both groups. When a pair matches
across all rows, the compiler keeps the existing code for that setting.

With different frequencies the compiler stores the formation rate in bits
4 and 5 of byte 2 in each ten-byte encounter row. Only optional firing
phases check the actor's route state. With different speed caps, the compiler
uses the space at `3CD6..3D01` for a selector and eleven formation speed
coefficients. It reads the saved shooter after a bullet slot is allocated.
Neither choice requires another actor scan, new RAM or additional ROM space.

Both bullet speed columns accept whole percentages from 100 to 150.
Each bullet gets a random radial speed from the stage's original speed to
the selected cap. Fixed-point rounding can leave the fastest sample
slightly below the cap.

**Regular aim variation (Q)** and **Formation aim variation (R)** both accept
whole percentages from 100 to 200. At 100, enemies use the original target,
including its movement lead. At 150, each shot can deviate by up to half the
stage's original firing half-angle to either side, rounded down. These settings
leave firing frequency, bullet speed, player shots and chance-stage rules alone.

The firing ship determines which setting applies. An incoming ship uses R
until it leaves its route. A center attacker diving alongside it uses Q.
Older workbooks with a single aim column use that value for both settings.

If Q and R match on every row, the build keeps the original aiming code.
Otherwise the build stores eleven formation coefficients at `0BA4..0BAE`,
using padding around the planet approach routine. At stage setup the game
caches one coefficient at `9E3F`. Each reachable aim attempt checks the
firing actor's route state once. This adds no movement updates or slot scans.
Different percentages can change which shots qualify and how often the game
reuses a cached spread limit.

A headless MAME measurement at 3.072 MHz timed the aim routine alone with
a 32-unit half-angle, 64 refresh samples per state and percentage, alternating
cold and warm product caches. At 200%, enabling separate aim added about
0.023 ms per reachable attempt. Changing formation aim from shared 200% to
separate 150% added about 0.05 ms with a warm cache or 0.14 ms with a cold
cache. The 200% shortcut needs no cached product. Multiple attempts can occur
in one frame, so these measurements do not guarantee a 16.5 ms frame time.

**Asteroid wait: min/max seconds** and **Beam wait: min/max seconds** choose the next start-to-start
interval at actual appearance. `stock` in both cells preserves original
timers. A new regular stage also chooses its initial wait. A busy object pool,
an active hazard or another native eligibility gate can delay an appearance;
the timer never forces allocation. Chance stages retain their original rules.
The native one-byte clocks limit asteroid waits to 4.2075 seconds and beam
waits to 8.415 seconds. Values are rounded to the nearest native tick: one
game frame for asteroids, two for beams. Countdown pauses outside the native
combat timer path, including READY/travel. Stage/turn cleanup resets the new
schedule; a same-stage death retains the native timer behavior.

**Beam endpoint gap: max %** is endpoint distance relative to stock, at the same
radius. 100 retains the original width; higher values randomly select a
width from stock up to the cap. Supported integers are 100..250. Selection
uses whole angular units, so the cap is rounded down to a realizable width.
At 250% the largest half-angle is 51 steps, giving 248.12% of the stock gap.
The sweep divides the nine-bit product of phase and half-angle by four.
The same selection drives both endpoint angles and the eight sweep phases;
collision continues to follow those positions. No extra sprites are added.

The original workbook started with a 133% bullet-speed cap. The later spacing
trial reset that cap to 100%. Read your saved workbook for current values; the
examples in this guide do not replace them.

The JSON keys are `enemy_shot_speed_max_percent`,
`enemy_shot_spread_max_percent`, `formation_shot_spread_max_percent`,
`asteroid_interval_min_seconds`,
`asteroid_interval_max_seconds`, `beam_interval_min_seconds`,
`beam_interval_max_seconds` and `beam_width_max_percent`. Generated JSON uses `null` for
each `stock` interval cell. Both ends must be stock or both must be numbers.

Format4 packs density and encounter settings into the existing 132-byte
table: eleven ten-byte rows, fourteen native/private prefix bytes, six packed launch-spacing
bytes and two padding bytes. It replaces the older four three-byte policies per loop.
Source-built code
at shared A720..A7EF and main 9680..977F implements the controls. Boot requests
1,2,4,5,6,3 load it on the original CPUs; the final request restores A600.
Physical FD84..FF53 holds the new raw Z80 source. The original FEE8 diagnostic
sum now uses FF54..FFEF plus 101 existing non-executed helper-padding bytes
(257 total), covering every 16-bit correction without changing tuning. See
[checksum compensation](CHECKSUM_COMPENSATION.md); vectors remain unchanged. The settings
do not increase the 13 moving slots or 10 enemy-shot pool. The previously
recorded timing/deployment restriction remains in force.

Use the workbook's blue-numbered cells to change settings. Presets have
drop-down lists; numeric settings have limits. For either hazard, enter `stock`
in both interval cells or positive seconds in both, with minimum <= maximum.
Build-time validation also checks pasted values, formulas and paired ranges;
invalid edits never replace the generated JSON. Keep the sheet name, headers,
trip numbers and matching stage ranges.

```powershell
.\build.ps1 -SkipDeployment -SkipPackageChecks
.\Start-Mame.ps1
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
DIP/stage/phase record. At `4194` the loader caches the selected profile in
`9B2D`. The stage reader at `0DDB` returns the board byte until `961E` bit 7
records rollover. It then returns 240 plus the current warp phase, keeping
the final tuning row for motion, spacing, fire, hazards, attackers and armor.
The encounter cache still compares the raw stage byte on its fast path.
The native overall counter remains eight bits and player save/restore remains
unchanged. The former parameter record4122 exactly duplicated42CD; its two
pointer references still alias42CD.

New-stage READY setup prepares the profile without copying native parameters.
The regular4171 call later still copies the native record. Stage preparation
also refreshes spacing/caps for direct chance-stage selection.

Three stock parameter records had a zero native bullet allowance. Nova sets
those fields to 4/8/8. The opening pause now matches its second phase, and
the final firing windows fit the full DIP range without counter wraparound.
The configured bullet cap and chance-stage veto still apply.

Boot expands all eight native vector tables into9C00..9DFF once, after the
helper bootstrap and before gameplay. These tables stay at their original
magnitudes. The native autonomous index0..17 selects120,140,150,160,170 or180
through `44A2`. The index stays at 17 across later trips.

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

| Enemy firing frequency % | Eligible opportunities /128 frames | Relative to original Gyruss |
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
Physical FF54..FFEF plus101 reviewed helper-padding bytes retain the native
16-bit FEE8 diagnostic sum;
main integrity loops, failure branches and native vectors remain enabled.
There is no replacement processor, extra memory, larger chip or emulator injection.

Speed increases retain native warning bearings and discrete origins.
The outer marker is centered at108px inside the sampled111..105px crossing
band; the actual111px ship orbit and40..44 gate test remain unchanged. Equivalent
combat/chance batches on Neptune and Uranus are globally rotated to their shared reference origins
before randomization. Their internal layout, routes and launch waits remain
unchanged. All48 types retain sixteen discrete origins, both directions and small
background cues. Warning geometry does not change the within-group launch
gaps. The current scheduler overlaps previews with the outgoing formation and
adds no launch hold. See the current warning policy linked above.

When random formations are enabled, every group gets a random direction.
Ordered stages keep the counterclockwise sweep at two warps.
See [Formation direction](FORMATION_DIRECTION.md).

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
.\Start-Mame.ps1 -Stage 7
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
.\Start-Mame.ps1
.\Start-Mame.ps1 -Stage 25
```

Run these from `C:\code\GyrussNova`. Board25 starts loop2;49 starts loop3;
73 starts loop4. F1 advances a board; Shift+F1 opens the existing stage selector.
The launch script checks the source/package binding and uses this local archive.

For later edits, geometry runners derive their active Entry/Bonus pairs from
JSON. `tools/Find-ProgressionWarningBins.ps1` fits a reviewable bearing/bin
proposal from the generated source-built path fixture; it never writes ROMs.
`python tools/record_relative_progression_validation.py` records matching local
reports and preserves the candidate without deploying it or approving hardware.

## Drawing planets without replacement

`random_formations` is a strict per-loop boolean generated from the workbook's
Yes/No column. Bit7 of row byte2 and cache9EAD controls selection; the low
nibble holds the native slot prefix. Bit 6 controls mixed chance formations. When
set, all four groups use the destination planet's bonus sprites, including
groups that follow a regular formation's path.
The independent spacing settings use the packed table at 9F96 through 9F9B.
No table size or actor/bullet pool changes are required.

Each wave draws four different planets. Each planet gets one place in
the pool regardless of how many formations it supplies. The preview
chooses a formation from that planet using the following catalog IDs.

| Source planet | Combat and survival | Bonus |
| --- | --- | --- |
| Neptune | 0 | 24?27 |
| Uranus | 4 | 28?31 |
| Saturn | 8, 9 | 32?35 |
| Jupiter | 12, 13 | 36?39 |
| Mars | 16, 18 | 40?43 |
| Earth | 20, 21 | 44?47 |

After k draws, the high byte of the random sample times (6 - k) gives
a rank among remaining planets. The picker walks earlier ranks in reverse
order, incrementing the new rank each time it reaches a removed position.
This takes at most three comparisons and never retries.

The top two bits of the low product byte select a bonus record. Combat
and survival use the top bit for planets with two eligible formations.
With column H enabled, the third fractional bit selects the regular pool
for about half of the non-Earth draws on a randomized chance stage.
The planet is removed once regardless of the pool. A regular group retains
its own icon and motion vector. Both streams expand to five ships and use
chance-stage launch spacing, movement speed and exit rules.
A separate sample determines rotation and direction. The warning and
the incoming ships use the same choices.

The count at 9E9C returns to zero on the fourth draw. Stage initialization
and death also clear it, so old ranks at 9E9D through 9EA0 are ignored.
Bonus setup loads the destination loop profile before its first preview,
including when a developer jump skips the preceding combat stage.

Random regular groups contain nine enemies each, preserving36 identities across
four groups. The ten-record Neptune source supplies the first nine records;
its paired second stream still begins at index5. Chance groups remain ten,
forty total. Survival overrides the released count to six, preserving12 seeded
plus24 incoming enemies. With the policy off, native source counts are retained.

The chosen catalog ID lives in9B2F, separate from the virtual actor's native
state at 9B2E. Selection saves the compressed ROM descriptor at 9B0C.
The foreground forecast expands it at 97D0, then publishes 97D1 with a
single word store. Bit 7 of the pointer high byte distinguishes RAM from
ROM. If release arrives first, it runs the same expansion immediately.
Preview leaves actor slots and 91FE alone. Release takes the count from
the resolved block, normalizes it and clears the queue. Each primary actor captures its source vector index in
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
FF54..FFEF remains part of diagnostic compensation. Together with101 reviewed
helper-padding bytes, the257-byte adjustment area covers every16-bit sum.
The build rejects overlap with executable code or a changed padding layout. Cold/warm loader
and postboot-write tests remain necessary for each candidate. All native
integrity algorithms and populated chip capacities are unchanged.
