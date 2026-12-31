# Gyruss Nova

**[Continues and initials](docs/CONTINUES.md)**

After losing your last ship, press your own Start button to continue. Hold Up
and press your Start button to end the run. Use Up or Down to choose letters
and either Start button to confirm each initial.

**[Illustrated instructions](docs/ATTRACT_GUIDE.md)**

After the high scores, the first page shows enemy points, armor and
formation signals. The second explains the chain and ending bonuses.
Insert a coin or press Start in free play to skip either page.

**[Interactive formation guide](docs/formation-indicators.html)**

See all 10 regular and 12 bonus indicators beside animated flight paths.
Pause, rotate or mirror a route to match what you saw in play. The gold
symbol shows the main turns. The curved arrow in the game shows the initial
direction and whether the ships turn clockwise or counterclockwise.
The symbols and arrows pulse gold together, even when you aim or fire
through them. Line up with the arrow and allow time for the shot to travel.
Ships entering from outside cross the arrow at your orbit. From the center,
Mars and Jupiter's Low Curl (the open D) cross at 15 pixels, Jupiter's High
Curl at 16 pixels, and the paired Neptune and Saturn bonus streams at 19
pixels. The shape can sit on either side of the arrow. Randomized formations
keep their own crossing distances on every planet.

Open the HTML file in a browser. It works offline and refreshes automatically
with every Nova build, including source-only builds.

**Current source is an undeployed capacity experiment:** thirteen moving slots
and ten enemy bullets, with reduced update/collision/copy/render work and
[adaptive combat stars](docs/ADAPTIVE_COMBAT_STARS.md). See the
[13/10 trial and results](docs/THIRTEEN_TEN_TRIAL.md). Installation/release is
blocked; the installed game has not been replaced. Earlier15/12 and admission-only
measurements remain in [historical trials](docs/CAPACITY_TRIAL.md).

**Enemy, obstacle and projectile limits:**
[Gameplay object pools](docs/GAMEPLAY_OBJECT_POOLS.md) categorizes formations,
center enemies, orbs, asteroids, endpoint/wave hazards, both shot pools and
their shared state, graphics and timing limits.

**Edit wave speeds, difficulty and hazards in the spreadsheet:**
[GyrussNova-Tuning.xlsx](GyrussNova-Tuning.xlsx) combines gameplay settings in one
table. The Field guide tab and header notes explain each column. Save your
edits, then run `.\build.ps1 -SkipDeployment` and `.\Start-Mame.ps1`.
The build validates the workbook and generates JSON/assembly automatically;
there is no separate Markdown or JSON editing step. On a fresh workstation,
run `python -m pip install -r requirements.txt` once.
See [progression tuning](docs/PROGRESSION_TUNING.md) for implementation notes
and supported behavior. The hardware release remains blocked.

**Perfect bonus messages** are in [GyrussNova-BonusWins.xlsx](GyrussNova-BonusWins.xlsx).
Edit column C for the planet and loop in columns A and B, save, then rebuild
as above. The game centers up to two lines of 24 characters each.
See [bonus message formatting](docs/COMBAT_CHALLENGES.md#perfect-bonus-messages).

A gameplay and graphics variant of **Konami's 1983 Gyruss**, using MAME's
`gyruss` parent set and the development approach from `C:/code/MsPacIsBack`.
The variation displays **©COWNAMI 1983** on its title screen. Its
scoring and sound remain original. Enemy shooting now has 25% more eligible
firing opportunities, a 25% wider firing cone (rounded to whole angular units),
and incoming travel speeds from 100% to 133% of each stage's normal speed.
See [enemy firepower](docs/ENEMY_FIREPOWER.md) and
[copyright implementation](docs/COPYRIGHT_NAME.md).
Enemy targets now cover your current position and about 30 degrees to either
side; see [wide spread and travel speed](docs/WIDE_SPREAD_SPEED.md).

Spinning-ball groups keep their first two appearances per life, then appear
at random positions at least90 degrees apart around their circle. Death resets
the sequence. See [random spinner circles](docs/RANDOM_SPINNER_CIRCLES.md).

Orb groups now appear on every regular combat wave, including when all ordinary
enemies are cleared quickly. See [guaranteed orbs](docs/GUARANTEED_ORBS.md).

Every planet now starts with3 warps: normal formation, left/right reflection,
then top/bottom reflection of the original. This includes opening Neptune.
See [three-warps formations](docs/THREE_WARP_FORMATIONS.md).

Planned work: varied enemy movements/formations, a couple of new enemy types,
more asteroids and more aggressive enemies. All features must fit the original
board, populated ROM capacities, physical RAM and measured frame/sprite budgets.
These requirements are recorded in [AGENTS.md](AGENTS.md).

See [game rules](GAME_RULES.md) for the initial analysis of difficulty,
enemy firing windows, bullet limits and player targeting.

## Build, test and play

After building, double-click `Start-Mame.bat` or run it from Command Prompt.
It accepts the same options as the PowerShell script, such as `Start-Mame.bat -Stage 49`.

Run in PowerShell from this directory:

```powershell
./build.ps1
./Start-Mame.ps1
# Optional original reference or interactive debugger:
./Start-Mame.ps1 -Tree originals
./Start-Mame.ps1 -Debugger
# Jump to board49 after starting a game:
./Start-Mame.ps1 -Stage 49
```

The build creates only `src/gyruss-nova/build/mame-roms/gyruss.zip`.
MAME tests the complete ZIP and `Start-Mame.ps1` loads it directly.
The source archive under `roms/` is immutable.

Deployment remains blocked by hardware timing checks. When enabled, it
verifies the new ZIP before atomically replacing
`C:/games/mame/MAME 0.158 ROMs/gyruss.zip`. It saves no backup ZIPs.
Packaging retains all **22 files and three folders**, with
sound and clone contents checked byte for byte. Shared parent changes may also
affect clones; preserving them does not establish unchanged clone gameplay.

The project launcher enables **F1** to skip a board and **Shift+F1** to select
a board/loop. Both stop at board 72 in Nova. See [developer controls](docs/DEVELOPER_CONTROLS.md).

For Nova, open **Tab ? Plugin Options ? Gyruss Nova ? Extra lives**.
Choose no extra lives or one every 25K (default), 50K or 75K. Reset to
apply the change. The stock Bonus Life labels remain in the DIP Switches
menu. See the [switch mapping](docs/LIFE_COUNTER.md#choosing-extra-lives)
for launching without the project plugin.

Keys use standard MAME bindings: **5** coin, **1/2** start, arrows move,
**Ctrl** fire, **Tab** settings, **Esc** exit. Interactive validation is still
required before gameplay-ready or hardware-ready claims.

```powershell
# Source-only CI path: no ROM inputs, sound, packaging, MAME or deployment.
./src/originals/asm/build.ps1 -SkipPackaging
./build.ps1 -SkipPackaging
python -m unittest discover -s tests -p 'test_*.py' -v

# Restore complete local packages after source-only builds:
./src/originals/asm/build.ps1
./build.ps1
./src/gyruss-nova/asm/test-mame.ps1 -Installed
```

`-SkipPackaging` and failed builds invalidate old local packages. Installed
archives are not silently deleted on a failed build; consult the current
verification/deployment reports and rebuild before use.

### Gameplay regression checks

Every Nova build checks formation placement and parked single-shot coverage
before packaging. With a current local ZIP, run
`python tools/run_gameplay_regressions.py --quick` for ship arrival timing,
input response and aimed shots. Omit `--quick` for the full suite, including
the [four-loop timing test and collision checks](docs/TESTING.md#nova-gameplay-regressions).

## Structure and tools

| Path | Purpose |
| --- | --- |
| `src/originals/asm/` | Canonical physical gameplay chips and graphics/PROM source. |
| `src/originals/ghidra/Gyruss.gpr` | Local main-Z80 and Konami-1 analysis. |
| `src/originals/HARDWARE_MAP.md` | Memory, physical chip and sprite mappings. |
| `src/originals/GAME_RULE_TRACES.md` | Cross-function gameplay evidence and open questions. |
| `src/gyruss-nova/` | Named variation; all future behavior changes go here. |
| `src/gyruss-nova/BASELINE.json` | Source digest and canonical build/Ghidra/MAME evidence. |
| `src/<tree>/build/` | Generated chip images, listings, symbols and verification records. |
| `tools/` | Bootstrap, source builds, Ghidra scripts, package tests and launcher. |
| `tests/` | ROM-free regression checks and local MAME scenarios. |
| `docs/references/` | Pinned official MAME source and provenance. |
| `roms/` | Immutable, ignored local archive and extracted inputs. |
| `releases/` | Explicitly requested dated physical-chip exports. |

The same **Ghidra 12.2** distribution and **SjASMPlus 1.24.1** used by
MsPacIsBack are copied locally, with pinned assembler installation for CI.
MAME is the same configured WolfMAME 0.256 executable. See
[tool/workflow provenance](docs/METHODOLOGY.md) and [test scope](docs/TESTING.md).

The source currently includes an initial byte reconstruction with analyzed
labels/comments, not a fully understood instruction-level disassembly.
SjASMPlus assembles Z80 instructions and physical byte declarations. It does
**not** assemble 6809 mnemonics: the Konami-1 chip remains encoded DB source
until a suitable instruction assembler/encoder is added and validated.
Ghidra's Konami-1 view selectively decrypts opcode bytes; raw operands and
vectors stay unchanged. Never program that analysis view into an EPROM.

## Reproduce analysis

Build first, close the local Ghidra project, then run:

```powershell
./tools/Initialize-Ghidra.ps1 -Tree originals
# For variation analysis after future changes:
./tools/Initialize-Ghidra.ps1 -Tree gyruss-nova
```

The scripts seed memory maps, vectors, inline state tables and verified local
gameplay labels. Konami-1 traversal begins at native vectors and follows
direct control flow, applying encryption masks only at opcode fetches. Static
analysis does not prove that every dispatch target, data table or object use
has been discovered. Keep exact-package emulator evidence alongside traces.

`python tools/annotate_source.py --tree originals` is the explicit operation
that carries reviewed labels and selected traced Z80 instructions into source;
rebuild and reimport afterward. `python tools/export_graphics.py --tree
originals` creates an indexed grayscale sprite/tile atlas under that tree's
`build/graphics-analysis/index.html`, using source-built graphics only. The
atlas catalogs physical codes/pens; it does not identify unused artwork.

For a fresh workstation, supply the original archive locally, extract it with
7-Zip to `roms/gyruss/`, install/configure the same tools in `project.json`,
and build the committed source. `python tools/project.py bootstrap` is the
one-time initial import command and refuses to overwrite established source.
`python tools/project.py fork` refuses to overwrite the variation and requires
current canonical source, Ghidra and exact-package MAME evidence.

## Physical exports

When a dated physical export is explicitly wanted, run
`./release.ps1 -Date YYYYMMDD`. It rebuilds/tests normally and exports twelve
full-size gameplay/graphics/PROM files under `releases/YYYYMMDD/`; no sound or
complete archive is exported. Existing different images for that date are
rejected. A dated export is not certification for a real board; verify the
board revision, physical chip types, programmer settings and timing first.
