# Native sound-command limits

The canonical sound-Z80 analysis is in `src/originals/ghidra/Gyruss.gpr`,
program `sound-original.bin`. The original program has no tempo command.
Nova now changes the sound program locally for travel and results.

The pinned driver `docs/references/mame/gyruss.cpp` maps main C100 to the
sound latch and C080 to IRQ. The main CPU cannot address sound RAM or PSGs.
The sound Z80 maps8000 to that latch and6000..63FF to its own RAM.

Sound IRQ0038 calls0040. The canonical command decoder handles FF at0079
(clear effect queues6000..6003 and deferred effect6006),00 at0085 (also clear
music selection6004/6005),01..23 as effect selections,24..2A through0094 as
music selections, and2B..7F as ignored. High-bit commands go through00B0:
mask7F, compare/remove matching effects, optionally clear6006. They do not
set music tempo. In particular82 is an effect-stop command, not a speed flag.

0094 stores command-24 in6004 and clears initialized flag6005.0455 initializes
nine 12-byte channel records6008..6073 from04AC and the selected 18-byte pointer
row at0C32. The main sound loop waits for both edges of PSG port bit 04 at
00FE..010A, then updates music via0281.0281 decrements each channel duration;
02AE decodes the next note/duration from its stored stream. Duration classes
come from030C. These are local program/music-data operations, with no tempo
parameter in the external command protocol.

## Nova travel and bonus results

`src/gyruss-nova/asm/sound/tempo.asm` assembles eight spans of the first
sound Z80 chip. During local packaging, `tools/project.py` checks the original
instructions and effect pointers, then replaces only `0050..0052`, `0164..01A5`,
`01BF..01C1`, `039C..039E`, `0470..04A3`, `0C0A..0C0B`, `0C2A..0C2B` and
`0DBE..0DCA` in the packaged
copy of `gyrussk.1a`. The source-only build assembles these 144 bytes without
sound inputs. The original archive, second sound Z80 chip, 8039 program and
both board clocks stay unchanged. Nova needs its matching first sound chip.

The new-credit initializer at `5F50` selects the opening sweep via `0D0B`.
Both this path and the normal warp at `5C9A` queue `FF` to clear effects
first. Only a fresh start sends `2B`. Later warps use `05` even when a loop
brings the player back to Neptune. The sound CPU uses the same nine song
pointers and copies them in a loop to make room for the new command.

During initialization, `2B` becomes effect `05` with its normal priority.
The first slot's initialized byte at `6001` is 2 for that single sweep and
1 for regular playback. Replacement and completion clear the flag with the
effect. The opening takes one update per sound tick. All later sweeps take
two, including the sweep at the end of planet travel.

The [two-part intro](WAVE_MUSIC.md) ends at `0DBE`. Its displaced
continuation holds the next-song selector. Only song 1 (`25`) continues
to song 2 (`26`). Other songs still return to idle.

The nine calls starting at `0164` now share a loop over the same channel
records. Each channel gets two calls to `0281` for the results tune (`2A`)
and for planet music (`29`) while effect slot one holds the approach sweep
(`15`). The main CPU clears effects before starting the approach and again
at arrival. The planet melody continues at normal tempo during the bonus.
No extra stack word surrounds the music call because the end-of-song
routine pops its own return address. Other music gets one tick.

Only the update pointers for the hyperspace sweep (`05`) and approach
sweep (`15`) change. At double speed the wrapper calls the original routine
twice unless the first call signals completion. It preserves the original
sequence of pitch register values.

`python tools/test_sound_tempo.py` compares isolated MAME sound-board
events against the canonical package. `python tools/test_chance_audio.py`
checks the PCM from the three gameplay runs. The results observer also
checks the natural music end at `03A2` before the next stage starts.
These tests do not verify physical board timing.

## Armor hits

Both armor layers use the opening of effect `13` (hex). The main CPU sends
`93` after two frames (about 33 ms) for a parked ship, before the louder
part begins. A diving ship gets nine frames (about 149 ms). The sound
board has no per-hit volume command. The final kill follows its normal
explosion path.

The gameplay and attract sound gate at `5C4A` queues private tags `72` and
`79`. The drain at `5C22` translates them to `13` and loads the low nibble
into the shared countdown at `97C8`. A second hit restarts the countdown
when the command reaches the latch. The stop uses one latch slot and leaves
queued commands in order for the next frame. It targets only effect `13`.
`python tools/test_center_armor.py` checks the latch writes, including the
retrigger and a queued explosion on the cutoff frame.

The timer follows the two players' 36 pairs of armor bytes at `9780..97C7`.
The encounter loader ends at `977F`, and player saves end at `965F`. Cold
clear at `57DC` initializes the timer. The countdown belongs to the sound
board's current effect across player turns. In a 15,000-frame difficulty 5
MAME trace through four clears and nine deaths, only cold clear, cue delivery
and countdown wrote `97C8`. The latch received 36 two-frame and 16 nine-frame
pings. This trace covers single-player play. Service mode and physical board
timing remain unverified.
