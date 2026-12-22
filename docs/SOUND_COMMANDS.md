# Native sound-command limits

The user requested a 25% faster score jingle, conditional on keeping the sound
ROM chips unchanged. Initial read-only sound-Z80 analysis is in the canonical
`src/originals/ghidra/Gyruss.gpr`, program `sound-original.bin`. No sound ROM
or audio clock is modified, and no sound replacement is packaged.

The pinned driver `docs/references/mame/gyruss.cpp` maps main C100 to the
sound latch and C080 to IRQ. The main CPU cannot address sound RAM or PSGs.
The sound Z80 maps8000 to that latch and6000..63FF to its own RAM.

Sound IRQ0038 calls0040. The complete command decoder handles FF at0079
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

Consequently a faster complete score jingle needs different sound program or
music data. Merely exiting results sooner truncates the tune, and changing an
emulated audio clock would violate the original-hardware target. The delivered
revision therefore awards points immediately and plays the full original-speed
2A score tune, with 510 frames available for its approximately 8.2-second fade.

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
