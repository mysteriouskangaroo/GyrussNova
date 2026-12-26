# Nova input latency

The test requests a turn and a fire edge at the same frame boundary. Frame 1
is the next completed emulated frame. The endpoint is the first matching
write to video sprite RAM. Host input polling, display scanout and monitor
latency are outside this measurement.

| Starting at the bottom, state 7 | Previous build | Updated build |
| --- | ---: | ---: |
| Single shot | 3 | 2 |
| Left turn | 4 | 2 |
| Right turn | 3 | 2 |

The old main Z80 interrupt copied the previous ship and shots before sampling
the controls. Both inputs were read on frame 1. Fire allocated a shot that
frame, but the shot missed the copy until frame 2. The video CPU displayed
the preceding list while preparing the new one, adding the remaining frame.
A left turn started at +146/256 of an angle unit. With the fractional byte
initially zero, only the second step changed the integer angle. The negative
step crossed an integer boundary immediately.

## Implementation

* The interrupt still selects the alternating buffer and signals A701 first.
  It selects the cabinet side, samples the five ports, and calls the new
  dispatcher at 04BE before 0244 copies the sprite records. After the complete
  copy, a little-endian word store clears A701 and sets A702 in order.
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

The build with archive digest
`5104d88e1b14f4d8fc4b7d5053833832753e2b456b3f8f6f0e84036e2a6b2d69`
passed a 15,000-frame `python tools/profile_motion_budget.py --stage 49`
run at difficulty 8. Peak main update time was 16.187 ms against 16.500 ms,
with zero late returns or nested entries. Encounter timing and RNG vary.
In a separate opening-stage run alternating turns every 45 frames and firing
every six, all 1,799 A701 starts had a corresponding video CPU 6710 write.
Peak time between those writes increased from 13.713 to 15.553 ms. The video
CPU waits longer for A702. Neither run proves all raster deadlines or
authorizes a hardware release.
