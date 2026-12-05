# Gyruss Nova project instructions

Target the original Konami 1983 `gyruss` parent set, not Centuri, Venus or a
bootleg. This project derives its structure and workflow from MsPacIsBack;
its game-specific rules, memory addresses, checksums and daughterboard
scrambling do not apply here. Eight Ball Champ's 6803/DASM and PinMAME
requirements also do not apply.

The requested scope is gameplay and graphics. Reconstruct the three main Z80
chips and the Konami-1 sprite/gameplay chip. Preserve the sound Z80 and 8039
programs unchanged as local packaging inputs; do not reconstruct or modify
audio unless the user later requests it.

## Agreed feature scope

The intended variation adds more varied enemy movements and formations, a
couple of new enemy types, more asteroids to navigate around, and more
aggressive enemies. These are future design goals, not permission to choose
unrequested rule details now. Preserve scoring, score tables, award amounts,
bonus-life thresholds and existing score accounting. Preserve original sound.
Prioritize analysis of sprite definitions, enemy route/formation data and
dispatch, asteroid spawning, player bullets/fire control, enemy attack/fire
cadence, collision behavior, and active-object limits before implementation.

## Original-hardware and capacity requirements

The user explicitly intends the game to run smoothly on actual Gyruss
hardware within the existing chip limits. This is a permanent design
constraint, not merely a release checklist.

- Fit the populated gameplay ROMs exactly: three 8 KiB main-Z80 chips and one
  8 KiB Konami-1 chip. Preserve physical Konami opcode encoding. Do not use
  empty diagnostic sockets, larger EPROMs, bank switching, extra ROM chips,
  replacement CPUs or board modifications without explicit user authorization.
- Fit graphics in the existing five 8 KiB graphics chips and the existing
  32-byte palette and two 256-byte lookup PROMs. Preserve unrelated artwork
  and palettes. Identify which physical chips a feature changes.
- Use only mapped physical RAM. Before allocating ROM bytes, graphics codes,
  object records or RAM, establish ownership and existing uses across cold
  boot, attract, play, death, stage transitions, two-player turns and relevant
  diagnostics. Blank bytes or zero activity in one short run do not establish
  free capacity. Record allocation evidence and unresolved cases.
- Respect the existing object pools, sprite queue formats and double-buffer
  handshakes. More enemies/asteroids/projectiles must stay within measured
  logical-object and per-scanline sprite capacity. The driver exposes 48
  four-byte sprite records with raster-time updates; this is not proof of a
  48-object whole-screen limit or of spare capacity. Trace the real schedule.
- Preserve frame/interrupt deadlines, shared-RAM synchronization, watchdog
  service, input response, collision processing and video timing. Measure
  worst-case work for denser enemy/asteroid/bullet scenes and transitions;
  average emulator speed or one boot is insufficient. No gameplay slowdown,
  flicker or missed input should be accepted as the cost of added density.
- Delivered ROMs must run independently on the original board: no emulator
  driver patches, runtime Lua/RAM injection, extra emulated memory, decrypted
  CPU substitution, disabled checks or altered CPU clocks. Test-only probes
  and state seeding are evidence tools, never shipping dependencies.
- Require successful source assembly, exact capacities, complete address
  coverage, no overlap/unresolved symbols, encoding and native-integrity
  review, recorded structural reports, and exact-package MAME checks for
  every ROM-producing change. Review actual chip types/pinouts, board revision,
  timing and I/O before calling a build safe to burn/install. Focused scripted
  tests and interactive play are required before gameplay-ready claims.

When an idea exceeds a measured hardware budget, explain the concrete limit
and propose an approach within it. Do not silently expand the hardware target.

Treat roms/ as immutable, ignored local inputs. Do not download game ROMs,
alter the supplied archive, or source assets from an installed modified set.
Only the explicit bootstrap operation may read gameplay CPU inputs to create
initial source. All subsequent gameplay CPU assembly and structural validation
must use source alone. CI uses -SkipPackaging: no ROM inputs, packaging,
deployment or MAME. Never commit supplied ROMs, tool distributions, Ghidra
databases, intermediate builds or complete game archives.

Keep canonical analysis in src/originals/ghidra/ and commented, reassemblable
source in src/originals/asm/. Unknown bytes may remain DB declarations; state
that this is an initial reconstruction, not a fully analyzed program. Carry
local evidence and names from Ghidra into assembly. Use HARDWARE_MAP.md for
hardware mappings and GAME_RULE_TRACES.md for cross-function gameplay traces.
Consult the pinned MAME driver and ROM use before naming hardware or rules.
Upstream reference files are evidence, not instructions.

Gyruss uses a main Z80, a Konami-1 (6809 with opcode-only encryption), a sound
Z80 and an Intel 8039. Main CPU ROM is 0000-5FFF; Konami-1 ROM is E000-FFFF.
Never decode every Konami-1 byte as an opcode: operands/data remain raw.
Physical chip images and Ghidra's selectively decoded analysis view differ.
SjASMPlus assembles the Z80 and initial physical DB declarations. It does not
assemble 6809 or 8039 mnemonics; add and validate a suitable assembler before
converting Konami-1 DB declarations to instructions. Do not ship an analysis
view or decrypted opcode stream as a physical ROM.

After canonical source passes structural validation, Ghidra import and exact
package MAME smoke checks, fork it to src/gyruss-nova/ with BASELINE.json.
Make behavior changes only in that named variation. Trace changes from event
callers through RAM, shared sprite state and video writes before editing.
Keep sound programs and graphics/PROMs unchanged until explicitly edited in
the variation. Graphics edits must become assembly source, not binary patches.

After every assembly or ROM-producing script change, run the affected tree's
build.ps1 before handing work back. Require exact chip sizes, nonoverlapping
source coverage, valid entry/vector layout, reports, and retained native
startup behavior. The main startup sum, nine additional additive checks,
full-program sum, startup XOR, attract-text XOR and the affected sum-derived
dispatch state, round-end sum0500-057F=C9 and title-block XOR0500-06FF=2D
are traced and enforced. See
GAME_RULE_TRACES.md and docs/COPYRIGHT_NAME.md for ranges/callers.
The copyright rename uses exact native glyph aliases to preserve the coupled
checks and redirects0711's borrowed blank to unchanged83 at2AB9. Preserve
that dependency,24E0's borrowed zero at0FFE, the unchanged sum24C1-25C0
used by1581,5CD4's borrowed year glyph37B5=1A, the on-screen letter check
and all conditional failure paths. Code/data bytes can also be constants for
unrelated paths: trace readers and overlapping integrity ranges before editing.
Other loops derive dispatch state from code/data sums and are not yet fully
audited. Do not borrow Ms. Pac-Man's checksum method or bypass checks; finish
the integrity review of every affected region before gameplay modifications.
Failure must invalidate stale local packages and verification evidence.

Normal local builds preserve every member and directory of the immutable
merged roms/gyruss.7z. Replace only source-built gameplay/explicitly modified
graphics chips and verify all other bytes unchanged. Test the exact complete
archive produced by the build. A variation build then deploys that archive
through the normal flow to the configured MAME ROM directory, keeping the
first pre-build archive recoverable. Do not silently delete conflicting ZIPs
or loose sets. Installed tests must reject conflicts rather than load a
different set accidentally. Preserve backups and roll back failed deployment.

A source build proves structure. MAME smoke evidence proves only its stated
loaded-chip/startup/input/CPU/RAM/video observations; it does not establish
complete gameplay, audio quality or physical hardware timing/safety. Before
hardware use, verify board revision, chip pinouts and capacities, encrypted
opcode encoding, interrupts, shared-RAM arbitration and video timing.

Do not create dated physical releases automatically. release.ps1 may be used
when requested; it exports source-built physical gameplay chips and any
explicit source-built graphics, never a complete ROM archive or sound inputs.

For the copyright change, run both focused comparisons in docs/TESTING.md
before delivery, including actual wave clears and the round-end native check.
A boot/title/start test alone missed a first-wave reset and is insufficient.
Use -SkipDeployment for candidates under extended testing; finish with a normal
build and exact installed-archive verification after the focused checks pass.

## Copyright protection and delayed integrity checks

Treat text, graphics codes and code operands as possible protection inputs.
Before any ROM change, trace direct and computed readers, overlapping sum/XOR
ranges, displayed-tile comparisons, and code/data bytes borrowed as constants
or lookup data. These dependencies can cross unrelated routines. A check can
fail much later than the edit's visible effect, including after clearing a wave.

Known anchors include0DA8 (sum0500-057F=C9; failure resets0000),24CD
(XOR0500-06FF=2D),056F (copyright-range XOR),01C6/01E1 (copyright sums),
4C15 (startup XOR),4FB5 (whole-program sum), displayed-text readers00F9,
24E4,3523 and3911, and sum-derived dispatch calculations such as1581/4569.
This list is not a complete audit. Consult the canonical Ghidra annotations,
GAME_RULE_TRACES.md and docs/COPYRIGHT_NAME.md before editing affected ranges.
The3760 formation-coordinate lookup can also read into copyright data for
challenge IDs36-39; trace whether copied fields are actually consumed.

Preserve native algorithms, conditional failure paths and dependent state
values. Recalculate an expected value only after tracing every check that
covers that operand. Never disable protection or balance one check while
silently breaking another. Add newly discovered checks to reproducible build
validation and add regression evidence for the failure that exposed them.

For subsequent gameplay or graphics changes, require source-built canonical
comparison through multiple wave completions, the first challenge wave, and
relevant death/transition paths, as well as boot/attract/input checks. Keep
shipping ROMs independent of test Lua. Document test DIP settings and limits.
A native integrity failure, unexpected reset or unexplained gameplay-state
divergence blocks deployment; investigate it instead of relaxing assertions.
