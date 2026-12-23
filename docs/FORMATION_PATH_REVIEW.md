# Formation path review

The amber tile shows the main bends or crossings of the chosen route. Its orientation stays fixed so that a rotated or mirrored formation remains recognizable. The arrow beside it shows the initial direction over the first 16 movement frames after the marked crossing. Its stem shows the initial curve sense.

Every Nova build updates the [interactive formation guide](formation-indicators.html). Open it in a browser to pause, rotate or mirror the paths. The guide reads the assembled tiles and draws one representative per symbol from the movement tables. The dots follow individual ships with their launch delays at an illustrative speed. The 8 by 8 symbols simplify turns and enlarge small paths to keep them legible.

Run `python tools/analyze_formation_paths.py --replay` after a normal source build. It plays all456 actor records and72 reflected opening records through native26CF, compares every movement frame with the independent model, and writes [the interactive replay](../src/gyruss-nova/build/formation-path-review/index.html).

The opening three stages now use curved cues. Stage2 reflects the first wave left/right; stage3 reflects it top/bottom. The actual native replays verify those reflections, including the direction of the two spreading streams.

| Catalog | Planet | Mode / group | Source | Emanation | Low-route offset | Maximum fitted head error |
|---|---|---|---|---|---:|---:|
| 0 | Neptune | Combat / 1 | Center pair | Branch and connect | +67.50 deg | 18.92 deg |
| 1 | Neptune | Combat / 2 | Center pair | Branch and connect | +67.50 deg | 18.92 deg |
| 2 | Neptune | Combat / 3 | Center pair | Branch and connect | +67.50 deg | 18.92 deg |
| 3 | Neptune | Combat / 4 | Center pair | Branch and connect | +67.50 deg | 18.92 deg |
| 4 | Uranus | Combat / 1 | Outside | Curly Q | -135.00 deg | 12.03 deg |
| 5 | Uranus | Combat / 2 | Outside | Curly Q | -135.00 deg | 12.86 deg |
| 6 | Uranus | Combat / 3 | Outside | Curly Q | -135.00 deg | 12.86 deg |
| 7 | Uranus | Combat / 4 | Outside | Curly Q | -135.00 deg | 12.86 deg |
| 8 | Saturn | Combat / 1 | Outside | Short hook | -146.25 deg | 17.06 deg |
| 9 | Saturn | Combat / 2 | Outside | Long hook | +135.00 deg | 13.13 deg |
| 10 | Saturn | Combat / 3 | Outside | Short hook | -146.25 deg | 17.06 deg |
| 11 | Saturn | Combat / 4 | Outside | Long hook | +135.00 deg | 13.75 deg |
| 12 | Jupiter | Combat / 1 | Center | High curl | -78.75 deg | 14.04 deg |
| 13 | Jupiter | Combat / 2 | Center | Low curl | +90.00 deg | 16.79 deg |
| 14 | Jupiter | Combat / 3 | Center | High curl | -78.75 deg | 13.24 deg |
| 15 | Jupiter | Combat / 4 | Center | Low curl | +90.00 deg | 16.79 deg |
| 16 | Mars | Combat / 1 | Center | Twin loops | +90.00 deg | 13.53 deg |
| 17 | Mars | Combat / 2 | Center | Twin loops | +90.00 deg | 13.53 deg |
| 18 | Mars | Combat / 3 | Center | Loop back | +90.00 deg | 13.53 deg |
| 19 | Mars | Combat / 4 | Center | Loop back | +90.00 deg | 13.53 deg |
| 20 | Earth | Combat / 1 | Outside pair | Twin dips | -157.50 deg | 24.64 deg |
| 21 | Earth | Combat / 2 | Outside pair | Center rise | -146.25 deg | 16.49 deg |
| 22 | Earth | Combat / 3 | Outside pair | Twin dips | -157.50 deg | 24.64 deg |
| 23 | Earth | Combat / 4 | Outside pair | Center rise | -146.25 deg | 16.49 deg |
| 24 | Neptune | Chance / 1 | Outside pair | Overpass | +135.00 deg | 13.86 deg |
| 25 | Neptune | Chance / 2 | Outside | Double dip | -135.00 deg | 13.86 deg |
| 26 | Neptune | Chance / 3 | Outside pair | Overpass | +135.00 deg | 13.86 deg |
| 27 | Neptune | Chance / 4 | Outside | Double dip | -135.00 deg | 13.86 deg |
| 28 | Uranus | Chance / 1 | Outside pair | Diagonal loops | -135.00 deg | 13.86 deg |
| 29 | Uranus | Chance / 2 | Outside | Orbit | -135.00 deg | 13.86 deg |
| 30 | Uranus | Chance / 3 | Outside pair | Diagonal loops | -135.00 deg | 13.86 deg |
| 31 | Uranus | Chance / 4 | Outside | Orbit | -135.00 deg | 13.86 deg |
| 32 | Saturn | Chance / 1 | Center pair | Spiral | -90.00 deg | 13.24 deg |
| 33 | Saturn | Chance / 2 | Outside pair | Hourglass | -146.25 deg | 15.52 deg |
| 34 | Saturn | Chance / 3 | Center pair | Spiral | -90.00 deg | 13.24 deg |
| 35 | Saturn | Chance / 4 | Outside pair | Hourglass | -146.25 deg | 15.83 deg |
| 36 | Jupiter | Chance / 1 | Outside pair | Twin arches | +168.75 deg | 19.71 deg |
| 37 | Jupiter | Chance / 2 | Outside pair | Dome | +135.00 deg | 15.31 deg |
| 38 | Jupiter | Chance / 3 | Outside pair | Twin arches | +168.75 deg | 19.71 deg |
| 39 | Jupiter | Chance / 4 | Outside pair | Dome | +135.00 deg | 14.37 deg |
| 40 | Mars | Chance / 1 | Outside pair | Side split | -135.00 deg | 17.02 deg |
| 41 | Mars | Chance / 2 | Outside pair | Diamond | -135.00 deg | 13.88 deg |
| 42 | Mars | Chance / 3 | Outside pair | Side split | -135.00 deg | 17.02 deg |
| 43 | Mars | Chance / 4 | Outside pair | Diamond | -135.00 deg | 13.88 deg |
| 44 | Earth | Chance / 1 | Outside pair | Nested loop | -146.25 deg | 15.52 deg |
| 45 | Earth | Chance / 2 | Outside pair | Crescent | -146.25 deg | 15.52 deg |
| 46 | Earth | Chance / 3 | Outside pair | Nested loop | -146.25 deg | 15.52 deg |
| 47 | Earth | Chance / 4 | Outside pair | Crescent | -146.25 deg | 15.52 deg |

Offsets are relative to the outer-entry or inner-gate polar angle for the low native route. Routebit7 negates both the offset and curve sense. Random orientation, the wave reflection and cocktail orientation therefore transform the cue together with the actual path. The fitting set covers all48 types, both streams where present,64 fine angles,both route signs,both chance frame costs and nonzero retained fractions.

The new diagrams use the same tile allocation and warning state. For previous
emulator results see the [earlier validation report](RANDOM_FORMATION_ENTRANCES_VALIDATION.json).
That evidence predates the updated indicator graphics and selection code.

The frame-critical2x helper now reuses its first native vector lookup for the
second increment (4F37 ->4EDB ->4EF6). This changes execution cost, not movement.
Vector register/flag equivalence and complete native route comparisons are
required alongside the live gate and full-fire tours.
