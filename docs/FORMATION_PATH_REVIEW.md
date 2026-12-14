# Formation path review

The warning head describes the first16 movement frames after the displayed outer entrance or inner outward24px gate. The stem shows the initial curve sense. Later loops, reversals and attack releases are visible in the complete replay; an8x8 cue cannot draw every turn.

Run `python tools/analyze_formation_paths.py --replay` after a normal source build. It plays all456 actor records and72 reflected opening records through native26CF, compares every movement frame with the independent model, and writes [the interactive replay](../src/gyruss-nova/build/formation-path-review/index.html).

The opening three stages now use curved cues. Stage2 reflects the first wave left/right; stage3 reflects it top/bottom. The actual native replays verify those reflections, including the direction of the two spreading streams.

| Catalog | Planet | Mode / group | Source | Emanation | Low-route offset | Maximum fitted head error |
|---|---|---|---|---|---:|---:|
| 0 | Neptune | Combat / 1 | Center pair | cross | +67.50 deg | 18.92 deg |
| 1 | Neptune | Combat / 2 | Center pair | cross | +67.50 deg | 18.92 deg |
| 2 | Neptune | Combat / 3 | Center pair | cross | +67.50 deg | 18.92 deg |
| 3 | Neptune | Combat / 4 | Center pair | cross | +67.50 deg | 18.92 deg |
| 4 | Uranus | Combat / 1 | Outside | fan | -135.00 deg | 12.03 deg |
| 5 | Uranus | Combat / 2 | Outside | fan | -135.00 deg | 12.86 deg |
| 6 | Uranus | Combat / 3 | Outside | fan | -135.00 deg | 12.86 deg |
| 7 | Uranus | Combat / 4 | Outside | fan | -135.00 deg | 12.86 deg |
| 8 | Saturn | Combat / 1 | Outside | sweep | -146.25 deg | 17.06 deg |
| 9 | Saturn | Combat / 2 | Outside | sweep | +135.00 deg | 13.13 deg |
| 10 | Saturn | Combat / 3 | Outside | sweep | -146.25 deg | 17.06 deg |
| 11 | Saturn | Combat / 4 | Outside | sweep | +135.00 deg | 13.75 deg |
| 12 | Jupiter | Combat / 1 | Center | column | -78.75 deg | 14.04 deg |
| 13 | Jupiter | Combat / 2 | Center | column | +90.00 deg | 16.79 deg |
| 14 | Jupiter | Combat / 3 | Center | column | -78.75 deg | 13.24 deg |
| 15 | Jupiter | Combat / 4 | Center | column | +90.00 deg | 16.79 deg |
| 16 | Mars | Combat / 1 | Center | zigzag | +90.00 deg | 13.53 deg |
| 17 | Mars | Combat / 2 | Center | zigzag | +90.00 deg | 13.53 deg |
| 18 | Mars | Combat / 3 | Center | zigzag | +90.00 deg | 13.53 deg |
| 19 | Mars | Combat / 4 | Center | zigzag | +90.00 deg | 13.53 deg |
| 20 | Earth | Combat / 1 | Outside pair | pincer | -157.50 deg | 24.64 deg |
| 21 | Earth | Combat / 2 | Outside pair | pincer | -146.25 deg | 16.49 deg |
| 22 | Earth | Combat / 3 | Outside pair | pincer | -157.50 deg | 24.64 deg |
| 23 | Earth | Combat / 4 | Outside pair | pincer | -146.25 deg | 16.49 deg |
| 24 | Neptune | Chance / 1 | Outside pair | pincer | +135.00 deg | 13.86 deg |
| 25 | Neptune | Chance / 2 | Outside | sweep | -135.00 deg | 13.86 deg |
| 26 | Neptune | Chance / 3 | Outside pair | pincer | +135.00 deg | 13.86 deg |
| 27 | Neptune | Chance / 4 | Outside | sweep | -135.00 deg | 13.86 deg |
| 28 | Uranus | Chance / 1 | Outside pair | pincer | -135.00 deg | 13.86 deg |
| 29 | Uranus | Chance / 2 | Outside | column | -135.00 deg | 13.86 deg |
| 30 | Uranus | Chance / 3 | Outside pair | pincer | -135.00 deg | 13.86 deg |
| 31 | Uranus | Chance / 4 | Outside | column | -135.00 deg | 13.86 deg |
| 32 | Saturn | Chance / 1 | Center pair | cross | -90.00 deg | 13.24 deg |
| 33 | Saturn | Chance / 2 | Outside pair | pincer | -146.25 deg | 15.52 deg |
| 34 | Saturn | Chance / 3 | Center pair | cross | -90.00 deg | 13.24 deg |
| 35 | Saturn | Chance / 4 | Outside pair | pincer | -146.25 deg | 15.83 deg |
| 36 | Jupiter | Chance / 1 | Outside pair | pincer | +168.75 deg | 19.71 deg |
| 37 | Jupiter | Chance / 2 | Outside pair | pincer | +135.00 deg | 15.31 deg |
| 38 | Jupiter | Chance / 3 | Outside pair | pincer | +168.75 deg | 19.71 deg |
| 39 | Jupiter | Chance / 4 | Outside pair | pincer | +135.00 deg | 14.37 deg |
| 40 | Mars | Chance / 1 | Outside pair | pincer | -135.00 deg | 17.02 deg |
| 41 | Mars | Chance / 2 | Outside pair | pincer | -135.00 deg | 13.88 deg |
| 42 | Mars | Chance / 3 | Outside pair | pincer | -135.00 deg | 17.02 deg |
| 43 | Mars | Chance / 4 | Outside pair | pincer | -135.00 deg | 13.88 deg |
| 44 | Earth | Chance / 1 | Outside pair | pincer | -146.25 deg | 15.52 deg |
| 45 | Earth | Chance / 2 | Outside pair | pincer | -146.25 deg | 15.52 deg |
| 46 | Earth | Chance / 3 | Outside pair | pincer | -146.25 deg | 15.52 deg |
| 47 | Earth | Chance / 4 | Outside pair | pincer | -146.25 deg | 15.52 deg |

Offsets are relative to the outer-entry or inner-gate polar angle for the low native route. Routebit7 negates both the offset and curve sense. Random orientation, the wave reflection and cocktail orientation therefore transform the cue together with the actual path. The fitting set covers all48 types, both streams where present,64 fine angles,both route signs,both chance frame costs and nonzero retained fractions.

Warning lifetime and primary lead are both90 frames, about1.5 seconds. All populated chip sizes,56 owned glyph slots,48 transient RAM bytes and original actor/projectile pools are retained. See [implementation and bounds](RANDOM_FORMATION_ENTRANCES.md) and [the exact-package evidence](RANDOM_FORMATION_ENTRANCES_VALIDATION.json).

The frame-critical2x helper now reuses its first native vector lookup for the
second increment (4F37 ->4EDB ->4EF6). This changes execution cost, not movement.
Vector register/flag equivalence and complete native route comparisons are
required alongside the live gate and full-fire tours.
