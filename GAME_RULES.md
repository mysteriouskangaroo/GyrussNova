# Gyruss game rules: difficulty and enemy shooting

Green ships take three hits. Each armor hit and the final kill earn 50 points
while the ship is parked or 100 while it is flying. A ship hit once in the
center and twice in flight earns 250 points. All three hits in flight earn 300.
Special bonuses are separate.

The [interactive formation guide](docs/formation-indicators.html) shows
how each regular and bonus formation moves. The symbol follows the selected
route even when a random wave borrows it from another planet.

For enemy/obstacle categories, shared state pools, projectile ceilings and
renderer/timing limits, see [Gameplay object pools](docs/GAMEPLAY_OBJECT_POOLS.md).

For the current speed/firepower/bonus settings table and supported tuning
values, see [Progression tuning](docs/PROGRESSION_TUNING.md). Edit
[GyrussNova-Tuning.xlsx](GyrussNova-Tuning.xlsx); builds import its per-loop
table into progression.json. Native difficulty mappings are explained below.

Both players, HI-SCORE and the five ranked entries now use eight characters.
After99,999,999 the first character becomes A–Z: A0000000 is100,000,000;
Z9999999 is359,999,999. The player's next point wraps to zero; high/ranked
records retain greater values. Scoring awards retain their point values. See docs/EIGHT_CHARACTER_SCORES.md.

Lives show as one ship and a yellow number of spare ships:0 during the last
life. The internal total caps at255 (254 spares); extra-life awards at that
cap do nothing and deaths cannot underflow zero. Nova awards no extra lives or one every 25K, 50K (default)
or 75K. Each player keeps progress between turns. The HUD clears for initials entry.
See [Life counter and HUD](docs/LIFE_COUNTER.md).

Initial analysis, 2026-12-04. Target: Konami's 1983 `gyruss` parent.
These are static findings from the source-built canonical main-Z80 program
and its Ghidra listing, cross-checked with the pinned MAME driver. Relevant
findings describe the canonical program. The current variation changes are
documented separately in [enemy firepower](docs/ENEMY_FIREPOWER.md). This is a
starting rules document, not a complete gameplay specification or a measured
comparison of all eight settings. Addresses and byte constants are hexadecimal;
level numbers, table counts and durations below are decimal.

## Three trips to Earth

Each player has three trips of 24 stages. The counter beside the spare ships starts at
`TRIP 1/3` and advances to `TRIP 2/3` on stage 25 and `TRIP 3/3` on stage 49.
The third Earth bonus plays in full, including its usual points and any
earned extra lives. The player then sees Earth and hears the opening fanfare.

Each spare ship earns 25,000 points. The ship in play earns nothing, and
the ending payout cannot earn more ships. The ending shows the ship count
multiplied by 25,000 and the resulting bonus. It also shows **TIME PLAYED**
and a separate **TIME BONUS**. By default, each full tenth of a second saved
under 75 minutes earns 5 points. Only finishing all three trips pays it.
See [Time bonus settings](docs/PROGRESSION_TUNING.md#time-played-and-ending-bonus).

Game over shows time played alongside the score. Each player's clock runs
during live combat and playable chance stages, pauses between lives and
stages, and carries over on a continue.

After the spare ship tally and a pause of about two seconds, the final score appears below for ten more seconds. The other player can finish their own trips.

The ranking table's **STAGE** column shows the stage the player reached.
A loss on stage 41 records 41. Only finishing the third Earth bonus earns **ALL**.
Built-in entries have no recorded stage and leave the column blank.
See the [ending implementation and MAME checks](docs/FOUR_TRIPS.md).

## Nova combat rank

Each player starts at rank 0. Each new combat wave raises the rank by one,
up to 17. Bonus stages hold the current rank and enemies never fire there.
Losing a life or returning to Neptune does not lower the rank.

| First trip | 3 warps | 2 warps | 1 warp | Bonus |
| --- | ---: | ---: | ---: | ---: |
| Neptune | 0 | 1 | 2 | 2 |
| Uranus | 3 | 4 | 5 | 5 |
| Saturn | 6 | 7 | 8 | 8 |
| Jupiter | 9 | 10 | 11 | 11 |
| Mars | 12 | 13 | 14 | 14 |
| Earth | 15 | 16 | 17 | 17 |
| All later trips | 17 | 17 | 17 | 17 |

The original starts with two Neptune combat waves. On the second visit, the
3-warp wave uses rank 17. The planet counter wraps on the 2-warp wave,
setting rank to 8 before the regular increment brings it to 9. Nova starts
with three combat waves per planet. Only the planet counter wraps at Earth.
The per-player rank at `960A` stays capped, and the regular increment still
runs at `0DFD`.

DIP difficulty stays independent. Levels 1-4 use the current rank's row and
levels 5-8 use the next row. Rows 17 and 18 share the same settings. At the
default DIP 5, the initial firing window grows from 104 updates on and 26 off
at rank 0 to 243 on and 12 off at rank 17. The angled-shot cooldown drops
from 13 to 6 updates. In the original game at that DIP, the change from
rank 17 to 9 takes the window from 244 on and 6 off to 164 on and 18 off,
even though both rows allow eight bullets.

The workbook can keep raising firing frequency, bullet limits, speed and
armor after rank 17. Its separate center-attacker limits still follow the
warp count. Routes, aim, remaining enemies and timing can change how many
shots you actually see.

Nova sets the three stock zero bullet allowances at `2330`, `43EB` and
`446B` to 4, 8 and 8. A configured zero bullet cap still disables shots.
The opening record uses its later phase's 30-update base pause. The final
record uses 239 on and 16 off before DIP adjustment so even the largest
adjustment (+16 and -16) fits both byte counters.

## Nova formation-clear bonus

Regular formation-clear bonuses now progress through 1,000, 1,500, 2,000,
2,500, 3,000, 3,500, 4,000, 4,500 and 5,000, then remain at 5,000. The
progression carries across waves and resets to 1,000 when that player loses
a life. Each player has their own progression. Chance-stage awards retain
their established amounts and do not advance this counter. See
[progressive formation scoring](docs/PROGRESSIVE_FORMATION_BONUS.md) for
implementation and verification.

## What difficulty changes

Difficulty does more than increase bullet count. It changes the firing-window
schedule and a shared inter-shot cooldown. Levels 5-8 also select the next
entry in a progression table, which can change the available bullet slots,
firing cone and formation-attack parameters. Individual notches within 1-4 or
5-8 do not directly add another bullet slot.

The targeting method is shared across settings: enemies can aim at the ship's
current angular position or a fixed angle ahead of sustained movement. Once
launched, the normal enemy bullet follows stored movement parameters; it does
not keep reading the player's position to home in.

## DIP setting versus progression

The pinned [MAME driver](docs/references/mame/gyruss.cpp) assigns difficulty to
SW2:5-7, mask `70`: raw `70` is level 1, raw `00` is level 8; Konami's default
is level 5, raw `30`. Code `0FB7-0FC1` complements and shifts the DIP input at
`C000`, storing an internal value `d = level - 1` in `9444`. Startup `599D`
also reads the setting. Attract initialization can supply its own difficulty
(`2EF1` sets 2); attract footage is not sufficient to compare live DIP settings.

`960A` is a separate progression index, not the DIP value. Wave advancement
updates it at `0DBA-0E06`. Parameter loader `4171` selects:

```text
row = progression[960A] + (d >= 4 ? 1 : 0)
```

Each row at `41DF` contains three pointers. `900E` chooses the initial,
second, then repeating third parameter record. Consequently, a difficulty
comparison must hold both progression and this parameter phase constant.
Do not label an internal row as a specific planet without tracing the mapping.

## When an enemy is allowed to fire

Normal firing is handled by `2BB3-2D18`, called from enemy updates such as
`26CF` and `2978`. It requires all of the following:

- The frame counter's low nibble matches the enemy's phase field `+0F`.
  An eligible enemy gets an opportunity once per 16 counter values.
- Firing-window flag `939E` is enabled, the player is live (`9000 = FF`),
  the challenge-stage flag `91AE` is clear, and shared cooldown `90BE` is zero.
- The chosen player/lead angle lies within the enemy's firing cone. The
  modular test is `target - enemy_angle + w < 2*w + 1`, with `w` from `92AE`.
- The enemy passes a position threshold and an available projectile record
  can be found. A failed opportunity does not guarantee a later shot.

There are eight physical logical-shot records, `9330-93A0`, stride 16, with
four-byte output records starting at `9918`. This allocator searches only the
first N records allowed by parameter `908E`. It further limits that search
while many enemies remain: 36 enemies permits at most 2 slots, 35 permits 4,
34 permits 6, and 33 permits 8. The stage-selected limit still applies.
Thus actual bullet density depends on the wave, occupied slots and firing
opportunities as well as the DIP setting. This is not a spare-capacity claim.

## Firing windows and shot spacing

Canonical parameter stores `4194-41A9` supply the base values used by
`1686-16C7`. Nova's loop-tuning implementation uses an equivalent compact
copy. The six record edits above retain the original formulas.

```text
enabled-window counter = base[90AE] + 4*d - 12
disabled-window counter = base[90DE] + 12 - 4*d
angled-shot cooldown   = base[905E] + 6 - 2*d
```

These are eight-bit calculations, so wraparound matters at late progression.
The window controller alternates counters `90EE` and `937E`, switching `939E`.
The shared shot cooldown is decremented at `16C8-16CF`. Values are update
ticks, not a promise of that many wall-clock frames in every game mode.

For example, at internal progression `960A = 1`, initial parameter phase
`900E = 0`, the source tables give:

| DIP level | Searched slots, before population limit | Angled-shot cooldown | Enabled window | Disabled window | Firing-cone half-width |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 5 | 21 | 88 | 42 | 24 |
| 2 | 5 | 19 | 92 | 38 | 24 |
| 3 | 5 | 17 | 96 | 34 | 24 |
| 4 | 5 | 15 | 100 | 30 | 24 |
| 5 | 6 | 12 | 114 | 26 | 26 |
| 6 | 6 | 10 | 118 | 22 | 26 |
| 7 | 6 | 8 | 122 | 18 | 26 |
| 8 | 6 | 6 | 126 | 14 | 26 |

The records are `42CD` for levels 1-4 and `2C37` for levels 5-8. Cone units
are angular byte units: 256 spans a full turn. This is one fixed internal
state, not a table of universal rates or a measured first-wave comparison.

An important exception: when target and firing angles differ by at most
3 angular units, `2CB1-2CB9` branches to `2D14`, sets the bullet's turn
counter to zero and jumps directly to activation at `2CFC`. It skips the
cooldown assignment at `2CEC-2CF9`. Nearly aligned shots therefore do not
reset the shared cooldown through this path. Actual volleys cannot be
predicted by treating the cooldown as a universal fixed interval.

## How bullets aim and move

The angle selection occurs twice, at `2BDB-2BEC` for firing eligibility and
`2CA0-2CB2` for trajectory setup:

```text
if (movement_state[943C] & 0F) == 0F:
    target = movement_lead_angle[900D]
else:
    target = player_angle[9001]
```

Nova samples controls and stages the ship and player shots before the sprite
copy. A turn from rest starts with one whole angle unit in either direction.
A fresh shot appears at the nose when the display has room. If an enemy
reaches the ship, a shot that kills it on that update prevents the ram.
An armored enemy that survives the hit can still kill the player.
See [input latency](docs/INPUT_LATENCY.md) for measurements and timing limits.

Player movement code `1898-18FC` maintains that movement state. At sustained
movement, `900D` is the current angle minus `40` in one direction or plus `40`
in the other: a fixed quarter-turn lead. Resting/aligned movement at `1910`
resets the movement state and copies the current angle to `900C/900D`.
This is a movement-dependent lead rule, not a measured interception calculation.
There is no difficulty-specific branch in this target selection.

At launch, `2C79-2CE9` derives the bullet's distance increment and angular
turn direction/timing. Update loop `2190-21F7` advances those stored values;
it does not reread the player's angle to retarget the shot. A bullet can turn
as it travels because of its launch parameters, without being a homing shot.

The distance increment comes from the table at `4474`, indexed by `960A`.
It progresses from signed fixed-point `FE67` toward `FE00`. The DIP is not
directly used for this lookup. Likewise, ordinary enemy movement's table
selection at `4ECB` uses `960A`. Do not equate a higher DIP setting with a
universal increase in enemy or bullet speed.

## Other aggression changes and cautions

The higher table row for levels 5-8 also supplies attack-burst duration,
formation-attack limits and pauses. `324B-3345` consumes `91DE`, `912E` and
`907E` to gate formation releases. Difficulty also enters a special-object
cooldown at `45FA-4606`; that object's full identity/lifecycle is still open.

Not every apparent difficulty calculation has an effect. At `2BF6-2BFE`, a
difficulty-adjusted value is calculated in A, then overwritten at `2BFF`
before `CP B`. B still contains the original `911E` threshold. Similarly,
`5FAF` loads difficulty immediately before another instruction replaces A.
These are not evidence of a difficulty-dependent threshold or delay.

Next useful evidence is a controlled live-play comparison at levels 1, 5 and
8: record successful launches, target angle, player movement, window/cooldown
state, active slots and progression. Include stationary and sustained-moving
targets, direct versus angled shots, death and challenge transitions. This
initial analysis did not run that experiment or change any ROM/build/deployment.
The later Nova implementation and its separate measured tests are recorded in
[enemy firepower](docs/ENEMY_FIREPOWER.md).

## Nova spinning-ball placement

Spread-out groups score in destruction order:1,500,2,000,2,500 points for
three orbs, plus3,000 for the fourth in four-orb groups. Every group restarts
at1,500. These awards apply to the power-up orb too, without changing its
pickup effect. The first two original groups retain their existing awards.

On a regular wave, the orbs appear once entry is complete and at most 17
ordinary enemies remain. Even clearing the last enemy leaves the group due.
The wave waits for pending orbs. Bonus stages have none.
See [guaranteed orb appearances](docs/GUARANTEED_ORBS.md).

Keep the first two three-ball appearances of each life in their original
pattern. From the third appearance onward, positions vary around the full
circle, at least90 degrees apart. Later groups rotate together while circling.
The sequence continues across waves and resets after death. Scoring, power-up
eligibility and the three-object limit remain unchanged. See
[random spinning-ball circles](docs/RANDOM_SPINNER_CIRCLES.md).

## Nova combat challenges

Each bonus stage has four groups of ten ships. They never fire. On trip three,
each source planet except Earth can supply either a regular formation or
a bonus formation. Earth always supplies a bonus formation.

A partial clear pays 100 points per kill. A perfect clear pays 10,000 points
on trip one, 20,000 on trip two and 30,000 on trip three.
See [chance-stage rules and validation](docs/COMBAT_CHALLENGES.md).

## Nova planet-wave sequence

Every planet now has three regular waves, including the opening Neptune set.
Wave1 uses the planet's original first-wave formation; wave2 reflects it
left-to-right, and wave3 reflects wave1 top-to-bottom. Captions count3/2/1,
then the native planet approach/chance stage follows. The pattern repeats in
later loops. First chance stage is board4; later chances are8,12,... .
See [three-warps formations and analysis](docs/THREE_WARP_FORMATIONS.md).


### Orbs after death

After your **first death** on a regular wave, you get another chance at
double shot. The three orbs return with the power-up in the middle, even
if you already saw them before dying or only one enemy remains.

After your **second death** on that wave, no more groups appear until your
next regular wave. Each player has a separate count. The deathless survival
bonus still requires a clean wave. See [orb recovery](docs/ORBS_AFTER_DEATH.md).

## Random formation entrances and advance warnings

With **Random formations** enabled, each wave draws four different source
planets from the six available. This applies to combat, survival and bonus
waves. Each group gets a formation from its planet and an independent
clockwise or counterclockwise direction. Once either Earth formation appears,
both Earth formations are out until you die or start the next wave.

With the setting off, the planet keeps its usual sequence and the primary
sweep at two warps stays counterclockwise. Other waves still randomize
direction. Whole groups share their transform, preserving paired streams,
launch order and spacing.

The [amber formation symbol](docs/formation-indicators.html) and curved arrow
mark where enemies cross the player's orbit on the way in or pass 24 pixels
from the center on the way out. Each arrow shows the first turn over 16
movement frames. Paired entries get separate arrows.

Regular and bonus waves show the next warning for **up to four seconds**.
The warning can appear as soon as the current group's second-to-last ship
appears. Opening groups and early clears can show it immediately. The symbol
and arrow disappear together when the next group appears, the timer expires,
or play is interrupted. A quick clear can shorten the preview. The warning
never delays enemies or their appearance sound. See
[warning scheduling](docs/FORMATION_WARNING_SCHEDULE.md).

Regular waits stay native; chance movement and launch spacing follow the
per-loop tuning table and enemies never fire. Live actor fractional positions
remain unchanged; live/forecast movement share the four-phase bonus clock. Discrete positions keep the
markers reliable across their rounding differences. Scores, counts and bullet
limits remain unchanged. See [implementation and tests](docs/RANDOM_FORMATION_ENTRANCES.md).
# Progression tuning controls

Current capacity source is experimental:13 moving slots/10 enemy bullets,
with adaptive stars and shortened scans/copies. Deployment remains blocked.
The installed game retains its earlier pools. See the
[13/10 trial](docs/THIRTEEN_TEN_TRIAL.md) for measured limits and allocations;
[Capacity trial](docs/CAPACITY_TRIAL.md) retains the earlier15/12 results.

See [Progression tuning](docs/PROGRESSION_TUNING.md) for the editable per-loop
table, separate formation/enemy movement presets and enemy firing intensity.
Working density controls add a center-attacker ceiling0..12 (legacy13 compiles
to12; the thirteenth record belongs to the independent asteroid), concurrent entry
attacker caps for each warp phase, and an enemy-shot ceiling0..10. Edit the
workbook and rebuild. All percentages use100% baselines. Entry/Enemy speed
advances complete native movement steps and timers faster, preserving route
size and formation layout. Bonus multiplies the entry clock. Fire opportunities
and bullet travel speed remain separately configured. Chance enemies never
fire. The overall board counter retains its native256-board limit.

See [Formation direction](docs/FORMATION_DIRECTION.md) for the wave-by-wave
direction rule and reusable clockwise/counterclockwise/random option.

Warnings clear when death starts, before READY. Native color-only updates no
longer strand a warning glyph in another palette/bank. See
[orbit placement and cleanup](docs/WARNING_ORBIT_AND_CLEANUP.md).


## Survival waves

From Pluto's first1-warp (board7) onward, each last regular wave starts with12
center enemies filling the innermost ring. Four formations bring six enemies
each; escaped arrivals fill the next ring outward, then the third, twelve per
ring. After the ship reaches the center, the ring appears with the new level's
warp announcement, with
fully initialized artwork. Parked enemies can be shot normally. One center enemy
at a time seeks an attack promptly whenever its movement slot is free, including
while formations enter; ordinary idle delays do not apply. Clearing the wave adds no extra points.
The last ordinary enemy is worth 2,500 if you have
not died on this survival wave; after a death it remains1000. Neptune's opening sequence and chance stages retain
their rules. See [Survival waves](docs/SURVIVAL_WAVES.md) for counts, radii,
per-player restoration, tuning locations and validation limits.
