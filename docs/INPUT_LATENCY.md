# Nova input latency

The test requests a turn and a fire edge at the same frame boundary. Frame 1
is the next completed emulated frame. The endpoint is the first matching
write to video sprite RAM. Host input polling, display scanout and monitor
latency are outside this measurement.

| Starting at the bottom, state 7 | Before input changes | Earlier input sampling | Current |
| --- | ---: | ---: | ---: |
| Single shot | 3 | 2 | 2 |
| Left turn | 4 | 2 | 1 |
| Right turn | 3 | 2 | 1 |

The old main Z80 interrupt copied the previous ship and shots before sampling
the controls. Both inputs were read on frame 1. Fire allocated a shot that
frame, but the shot missed the copy until frame 2. The video CPU displayed
the preceding list while preparing the new one, adding the remaining frame.
A left turn started at +146/256 of an angle unit. With the fractional byte
initially zero, only the second step changed the integer angle. The negative
step crossed an integer boundary immediately.

## Implementation

* The Z80 selects the alternating buffer and holds A701 and A702 low.
  It samples the five ports and calls the dispatcher at 04BE. The dispatcher
  returns carry set when player control ran, D pointing at the opposite
  display page, and A holding the ship state. INC A preserves carry and
  selects state FF for the live ship copy.
* At 2563, the live ship updates the first 16 bytes of the display bank
  from 9800. The video CPU already queued indices 0 through 3 at F566.
  They use screen coordinates. No slots are added or reordered. Setting
  A701 releases the video CPU only after all four pieces are coherent.
  A fast turn may cross a raster bucket boundary while the list still uses
  the previous bucket. The live audit checks for missing pieces.
* Carry survives the copy and gates normal fire at 1F30. A new shot at
  9900 is stored as radius and angle and has no guaranteed entry in the
  previous list. It needs projection and queue placement by the video CPU.
  Copying that data straight into live sprite memory would give incorrect
  coordinates. The full copy at 0244 and A702 still prepare the next list.
* Mode 3 states 5, 6, 7 and 17 run 1857 and 1F30 once from this dispatcher.
  State 5 retains its arrival gate at 122C. The old call sites skip the pair.
  The collision pass now sees the updated ship and shots. This can affect
  close dodges and hits. The collision tolerances and fire limits are unchanged.
* A counted loop for the same seven strided pairs at 04AB makes room for
  the dispatcher. The final byte and capacity tail still run through 04E7.
  No new RAM, graphics, clocks or video CPU code are required.
* Only the first signed steps at 19C7 and 19F5 change to -1 and +1.
  Subsequent acceleration entries and top speed are unchanged.

## Reproduction and limits

Run `python tools/test_input_latency.py` on the source-built Nova archive.
The probe uses normal coin, start and P1 inputs and observes sprite writes
across all 48 slots. Both directions passed in states 5, 6 and 7. Each run
started with a free shot slot. This does not time a held fire button, a
full shot pool, every ship angle or physical hardware.

The opening-stage audit alternated turns every 45 frames and pulsed fire every
six. It observed all 5,984 expected pieces in 1,496 live updates with no
late writes detected by the scanline check. This is a sample of emulated
sprite writes. The original hardware release restriction remains in place.

Run `python tools/profile_motion_budget.py --stage 49` to measure the
two CPUs under load. The `timing.ship_video` counters compare all four
display records against the ship shadow at release, watch writes to all
48 video slots, and track completion at the video CPU's 6710 write.
Only live gameplay with the arrival timer clear is sampled. The scanline
check assumes an upright display and the first visible row at 241 minus
the sprite Y byte, clipped to the active area.

The 15,000-frame difficulty 8 run on archive
`7ebf7dc9d8d24a4d27e0cf4445ba4ce95395c4d8251f89210ee2db38af0efbf3`
tracked 36,848 pieces in 9,212 live updates. All matched, with no incomplete
ship or unfinished handoff. Maximum main update time was 16.309 ms.
The latest observed video completion was 16.038 ms from main interrupt
entry. The 16.500 ms deadline leaves little margin in this sample.
