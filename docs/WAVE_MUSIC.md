# Three-warps wave music

Each player's first Neptune wave opens with both phrases of the original
intro. After the second phrase's final rest, the same three-warp music
as Pluto begins. Resumes and later loops go directly to the regular tracks.

| Caption | Sound command (hex) | Handler |
| --- | --- | --- |
| First Neptune start | 25 then 26 | 5DB6 then sound CPU |
| All other 3 warps | 26 | 5DBC |
| 2 warps | 27 | 5DC2 |
| 1 warp | 28 | 5DC8 |

The [opening warp sound](SOUND_COMMANDS.md) still plays at the original
speed on a new credit. It is independent of the music selector.

## Trace and implementation

The original start routine at `089A` reads the stage index at `960B`. For
stage zero it jumps to `5DB6` to play the introduction (`25`). Other stages
go through the phase table. Resuming at `08AD` bypasses that shortcut.

For fresh starts Nova reads the absolute stage byte at `9609`. Its two
low bits match the phase in the 24-stage cycle. The zero shortcut selects
`25` only at the start of that stage counter. Resuming reads the cycle at
`960B`, skips the intro and uses the four-entry table at `08A5`. The NOP
at `08A1` keeps the raw phase aligned with the three-warp captions.

The first channel of `25` plays through the rest at `0DBD` and reaches
`0DBE` about 14.6 seconds in, just before the original tempo change.
The song-end instruction invokes the usual cleanup and selects song 2 at
`039F` for the next tick. This reuses the full `26` track, including its
own tempo. If death or a different command interrupts the intro, there
is no pending timer that can restart it over the replacement music.

The handlers read the command bytes at `24FC`, `1203` and `08FF` and enqueue
them through `5C5B`. The intro handler and its byte at `2255` remain intact.
The gameplay observer checks the selection and delivery to the sound latch
at `C100`.

## Verification

Run `python tools/test_wave_music.py`. It calls both actual Z80 music entries
for both players across all 18 regular stages. It covers 72 canonical cases
and 144 Nova cases across two loops. Declared fixtures write mapped RAM only. It then uses ordinary
inputs at difficulty5/native255-lives DIP in canonical and Nova packages,
observing music selection and C100 delivery alongside multiple wave clears,
deaths, first chance stage, round checks and NMI timing. Nova also runs the
existing observer-only chance-stage assertions. `tools/test_sound_tempo.py`
compares the intro and handoff against both original song streams and
checks that an interrupted intro leaves the two-warp track playing. These are source/emulator
checks; subjective listening and physical-board validation remain separate.

See [turn boundaries and hyperspace](TURN_BOUNDARIES.md) for the current
reset, HUD erase and sound-command behavior.
