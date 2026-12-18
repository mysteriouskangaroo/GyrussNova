# Adaptive chance-stage stars

Chance stages now use the same pressure-based star reduction as regular
combat. They also hide the36 extra stars in unused parked-enemy views, instead
of animating the full native field. Remaining visible stars keep moving.
Formation speeds, layouts, launch timing, scores and collisions are unchanged.

The ordinary field has `max(0,4-floor((moving records + live bullets)/4))`
positions, each with two native pieces. With ten moving enemies and no enemy
shots, this leaves two positions/four pieces. Crowded scenes can have none.
Hidden positions and old projectile-star outputs are cleared. Chance-stage
enemy fire remains disabled.

The previous attempt to use only the combat helper left parked-view stars
visible and frozen. The new chance entry at5323 clears their36 radius bytes
9860..98EC before entering9EB7's adaptive live path. It touches no enemy
identity, actual projectile output or primary/private moving view. Chance
stages do not contain parked enemies; live tests must continue to verify this
invariant. Never use this unconditional clear for ordinary combat.

The wrapper uses22 instruction bytes in existing padding at5323,566B and07DD.
All three successors remain fixed. Chip capacities, RAM allocations, graphics,
sound and CPU clocks are unchanged. Native startup/integrity checks remain
enabled. Planet approach/travel keeps native3804/3831, and regular deaths
retain the original star/death-particle behavior.

The shared adaptive helper also restores the native `C0` respawn-radius base,
so recycled stars begin at192..255 rather than using the pressure-counter
remainder. This is cosmetic; no gameplay pool or tuning value changes.

Packaged-code fixtures cover both renderer banks, every moving/bullet pressure
combination, visible motion, hidden paired outputs, all36 cleared radii,
unchanged identities and real gameplay pictures. Live runs also check that
every visible star moves and that no parked enemy was hidden. Frame timing
and renderer audits are separate from these functional checks.

The final package passes144855 capacity checks, including308 new chance-star
pressure/bank cases and four native-respawn cases, plus4466 renderer cases
and cold/warm startup. Score, life/initials and19968 warning-origin cases pass.
Two15000-frame original-clock runs observe1238 chance frames in total: no
frozen visible stars, no visible parked-view stars, no live parked identities,
and at most four ordinary positions. There are no resets or gameplay tails
in these runs; the board49 run does include11 native death-effect tails.

Peak NMI time is23.742ms in the board49 run and23.941ms in board73, compared
with25.572/25.614ms in the saved pre-change scenarios. Cosmetic RNG changes
make these different live workloads, rather than identical-frame benchmarks.
The16.5000165ms deadline is still exceeded, with nested entries remaining.
Deployment and hardware export stay blocked, and the installed archive is
unchanged. Routine package checks were skipped as requested; the targeted
tests do not constitute full package or physical-hardware validation.

Exact source/archive bindings, raw audits and the bounded CPU change scope
are in [ADAPTIVE_CHANCE_STARS_RESULTS.json](ADAPTIVE_CHANCE_STARS_RESULTS.json).
