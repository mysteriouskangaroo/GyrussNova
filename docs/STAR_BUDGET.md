# Decorative stars and the capacity trial

The proposed policy is now implemented; see
[Adaptive combat stars](ADAPTIVE_COMBAT_STARS.md) for current behavior and tests.
The measurements below describe the unchanged earlier prototype. Its added
renderer had an offset bug, corrected with the star implementation, so these
queue estimates are historical observations rather than a clean speed comparison.

Reducing decorative stars is a useful candidate for both regional sprite
pressure and CPU cost. The pinned MAME video path draws tiles and sprites;
these moving stars are software-controlled sprite views, not an independent
free hardware starfield.

Native `38EF` selects eight dedicated star positions at `9938..9957`.
The regular `3831` path updates five and three through `3A37`; Konami
`F636/F645 -> F3F1` renders each position and its offset partner, up to sixteen
sprite pieces. `39B1` additionally updates six idle original projectile views;
`3938` can fill eighteen idle parked-enemy views. The mode and ownership checks
matter: never remove an enemy, real bullet or death effect as if it were a star.

The read-only15,000-frame board17/difficulty8 capacity run was repeated with a
queue-pressure observer. It leaves the actual game, queues, CPUs and ROM
unchanged, then calculates the following alternatives using the same queue
order and native regional caps:

| Decorative entries retained per queue | Predicted visible gameplay tail occurrences |
| ------------------------------------ | ------------------------------------------- |
| All, current trial                   | 239                                         |
| Every other entry                    | 6                                           |
| None                                 | 0                                           |

These are repeated clipped sprite-piece/queue observations, not239 enemies or
unique frames. Keeping every other entry is a queue estimate, not an implemented
half-density starfield. Its six remaining losses show that a fixed50% reduction
alone would not guarantee sufficient sprite room. Giving gameplay graphics
priority over optional stars is another candidate.

In the slowest19.390951ms NMI, the three measured main-star routines accounted
for approximately1.016927ms. This excludes their CALL/setup overhead and includes
their final RET. It does not measure how much Konami conversion or shared-ready
waiting would be saved by a changed starfield. Removing star calculations and
draws needs a rebuilt, live-tested implementation before claiming a timing fix;
hiding their artwork alone does not remove the CPU work.

The next reasonable starting point is half the decorative density during combat,
with optional stars yielding first in crowded regions. Preserve the planet
travel effect initially and measure it separately. No star-density ROM change
or deployment has been made for this analysis.

Reproduce with `python tools/profile_star_budget.py`. Full source/archive/script
bindings, actual failing gameplay observations and counterfactual limits are in
[STAR_BUDGET_RESULTS.json](STAR_BUDGET_RESULTS.json).
