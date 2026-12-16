# Konami Gyruss (1983): initial hardware map

Authority for this initial map: pinned MAME 0.256 `gyruss.cpp` mappings,
graphics layout and device configuration, cross-checked against source-built
program references. Actual PCB revision, schematics and physical socket
pinouts still require confirmation; do not infer socket identities from ROM
filenames alone. Sound remains outside reconstruction/modification scope.

| Processor | Function | Populated program ROM |
| --- | --- | --- |
| Z80, 3.072 MHz | Main game/input/object state | `gyrussk.1/.2/.3`: 3 x 8 KiB at 0000-5FFF. |
| Konami-1, 1.536 MHz | Sprite queuing/raster output | `gyrussk.9`: encoded 8 KiB at E000-FFFF. |
| Z80, ~3.580 MHz | Original sound program | `.1a/.2a`, unchanged local inputs. |
| Intel 8039, 8 MHz clock | Original DAC sound program | `.3a`, unchanged local input. |

Main 6000-7FFF and sound 4000-5FFF are unpopulated diagnostic sockets. They
are not spare populated ROM capacity available to the variation.

| Main Z80 address | Mapping |
| --- | --- |
| 8000-83FF / 8400-87FF | Color / tile video RAM. |
| 9000-9FFF | Physical work RAM, including logical object state and output shadows. |
| A000-A7FF | Shared RAM, aliases Konami-1 6000-67FF. |
| C000 | DSW2 read; watchdog write in driver (currently modeled as nop write). |
| C080 | System/coin/start read; sound IRQ write. |
| C0A0 / C0C0 | P1/P2 active-low movement bits0-3, fire bit4. |
| C0E0 / C100 | Coinage DSW1 / DSW3 read; C100 writes sound command. |
| C180-C187 | Addressable latch; C180 main NMI enable, C185 flip. |

| Konami-1 address | Mapping |
| --- | --- |
| 0000 / 2000 | Scanline read / IRQ enable write. |
| 4000-47FF | Local physical RAM. |
| 4040-40FF | 48 four-byte sprite records within local RAM; writes can update raster output. |
| 6000-67FF | Shared RAM (main A000-A7FF). |
| E000-FFFF | Physical encoded ROM. Vectors are raw big-endian words. |

The driver renders sprite records as X; code/bank; color/flip/high code bit;
Y (screen Y = 241 - stored Y). Bank = byte1 bit0; code = byte1>>1 plus byte2
bit5 as code bit7; palette = byte2 low nibble; X flip is inverted bit6; Y
flip is bit7. Each hardware graphic is 8x16, 4bpp, with two interleaved bank
views and 256 codes per view. Larger actors consume multiple records. Raster
reuse means 48 records is not a proven whole-screen logical-object limit.

Graphics physical storage is five 8 KiB chips: `.4` tiles; sprite region order
`.6`, `.5`, `.8`, `.7`. `.pr3` is the 32-byte RGB palette; `.pr1/.pr2` are
256-byte sprite/character lookups. Detailed route, sprite selection and input
traces belong in GAME_RULE_TRACES.md and local Ghidra/assembly comments.


## Nova survival-wave work-RAM allocation

`9C00..9DFF` now contains512 bytes of exact native movement-table data,
expanded from ROM quarters after native cold RAM clear and before NMI enable.
It is ordinary existing work RAM, not an added bank or executable overlay.
Live vector lookups retain their original cycle cost. `961F` is the survival
mode in the existing per-player32-byte stage save. See
[the rule/allocation trace](../../docs/SURVIVAL_WAVES.md) for cold-clear,
computed-access, stack, identity and integrity evidence and its limits.
No physical chip, clock, mapped range, sprite record or projectile slot grows.

## Extended scoring work RAM

Player scores occupy9B30..39 (two5-byte records); the five-entry ranked table
occupies9B40..67 (five8-byte score/initials records). High score extends the
existing940B..0D through940F. These remain in existing work RAM, disjoint from
warning9B00..2F and movement9C00..9DFF. No graphics, sound, clock or object
capacity changes. See docs/EIGHT_CHARACTER_SCORES.md for the allocation trace.
