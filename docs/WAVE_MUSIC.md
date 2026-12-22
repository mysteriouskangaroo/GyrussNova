# Three-warps wave music

The user's wave numbers refer to the warp captions. At game start, the
3 WARPS TO NEPTUNE wave plays the native introduction. The following
2 WARPS and1 WARP waves use the same music as those captions at other planets.

| Regular wave | Neptune | Other planets |
| --- | --- | --- |
| First /3 warps | Native introduction, command25 hex | Standard first-wave music26 hex |
| Second /2 warps | Standard second-wave music27 hex |27 hex |
| Third /1 warp | Standard third-wave music28 hex |28 hex |

On a death/resume, the existing08AD entry skips the special introduction and
selects26/27/28 for the current phase. Revisited Neptune follows the same
native special-entry selection when its cycle returns to0. Planet travel,
chance-stage announcement/results, jingles and every physical sound chip
are unchanged. No tempo or sound-program changes are involved.

## Trace and implementation

Original089A reads960B and selects5DB6 for0. Otherwise08A1 increments the
stage, masks to two bits, then RST30 dispatches through the inline pointer
table to5DBC/5DC2/5DC8/5DB6.08AD resumes through08A1 without the zero test.

The initial three-warps adaptation applied4F3F's(raw960B-1)mod24 mapping to
both music readers. That wrongly moved the introduction to raw1, the second
combat wave. The music change restores direct raw960B reads at089A/08AD
and replaces08A1's increment with NOP. Raw phases0/1/2 now select the
first/second/third music, with the native zero-stage special case at game start.
Formation, caption and planet readers still need their shifted4F3F mapping.

The native handlers borrow command bytes from2255=25,24FC=26,1203=27 and
08FF=28, then enqueue them through5C5B. Those bytes, queue/consumer code and
sound ROMs stay unchanged. The real-input observer checks the selected command
and its later delivery at C100, the existing main-to-sound latch.

Only eight main-program bytes change relative to the preceding source-built
variation:089A..089C,08A1,08AD..08AF, and the existing discarded low-ROM read
operand5FB0, which compensates the full-program sum. Main chips1 and3 change;
chip2, Konami1, graphics/PROM and sound bytes stay unchanged. All native
integrity algorithms and failure branches remain enabled, with no new RAM,
ROM capacity or runtime emulator dependency.

## Verification

Run `python tools/test_wave_music.py`. It calls both actual Z80 music entries
for all18 regular stage positions and both players:72 isolated cases per
source tree. Declared fixtures write mapped RAM only. It then uses ordinary
inputs at difficulty5/native255-lives DIP in canonical and Nova packages,
observing music selection and C100 delivery alongside multiple wave clears,
deaths, first chance stage, round checks and NMI timing. Nova also runs the
existing observer-only chance-stage assertions. These are source/emulator
checks; subjective listening and physical-board validation remain separate.

See [turn boundaries and hyperspace](TURN_BOUNDARIES.md) for the current
reset, HUD erase and sound-command behavior.
