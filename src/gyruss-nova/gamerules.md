# Gyruss Nova: agreed design scope

Scoring values and sound chips are unchanged. Enemy fire now has 25% more eligible phase
opportunities at every difficulty, a 25% wider firing cone rounded down, and
per-shot radial speeds from 100% to 133% of the native stage value. The eight
existing bullet slots, firing windows and cooldowns remain in force, so actual
shot counts depend on available slots and all other firing gates.
See [implementation and test limits](../../docs/ENEMY_FIREPOWER.md).
The current spread update assigns enemies aim lanes at the current player
angle and21 angle units to either side (about29.53 degrees). It replaces
the movement-lead target for these shots. See
[wide spread and incoming speed](../../docs/WIDE_SPREAD_SPEED.md).

Planned features are more
varied enemy routes/formations, a couple of new enemy types, more asteroids,
and greater aggression. Specific counts, movement designs and attack settings
have not been selected. All work must respect the original board, populated
chip sizes, physical RAM, sprite scheduling and frame-time limits in AGENTS.md.
See the canonical GAME_RULE_TRACES.md for verified entry points and open work.

[GAME_RULES.md](../../GAME_RULES.md) records the initial original-game
difficulty and enemy-shooting analysis. It describes the canonical behavior;
the current firing changes are documented separately above.

The title copyright now reads ©COWNAMI 1983. The original record size and year
are retained, using native font aliases and intact native integrity checks.
See docs/COPYRIGHT_NAME.md for the source and validation trace.

Bonus enemies move50% faster, with25% longer launch waits. The original planet travel remains, followed by a plain two-second
CHANCE STAGE banner. Points apply immediately,
without countdown chimes, followed by the complete native score jingle. A
bullet hit ends the challenge without a life loss, retaining earned points.
Four groups/40 targets and award values remain. Sound chips stay unchanged;
the existing sound program has no externally selectable faster tempo. See
[combat chance stages](../../docs/COMBAT_CHALLENGES.md).
