# Nova input latency

The test requests a turn and a fire edge at the same frame boundary. Frame 1
is the next completed emulated frame. The endpoint is the first matching
write to video sprite RAM. Host input polling, display scanout and monitor
latency are outside this measurement.

| Starting at the bottom, state 7 | Before input changes | Earlier input sampling | Current |
| --- | ---: | ---: | ---: |
| Single shot | 3 | 2 | 1 |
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
* Carry gates firing at 1F30. For a fresh single or paired shot, 201D
  checks that every required entry in the current display bank is empty.
  It copies the launch view and sets bit 7 of A701. Bits 4 and 3 encode
  the view offset and bits 1 and 0 encode the piece count. The video CPU
  uses the existing projection at F386 before displaying the queued list.
  If an entry is occupied or a raster bucket is full, the normal next-frame
  copy still runs. This preserves existing sprites and the bucket limits.
* The shot appears at the nose at display radius 50. The next two views
  use 51 and 54, then follow the normal track from 55 onward. The collision
  radius still starts at 40 and advances by five per update. Moving only
  the image keeps the first collision check close to the ship.
* On alternate frames the game checks for ship contact before the next
  regular projectile pass. The first contact in either enemy pool calls
  0258 to test all volleys at 59D7. The scan starts at 5946 with the
  alternate zero flag set. The helper at 5409 clears it after that first
  call. All hits consume their shots and the remaining misses cannot move
  during the same scan. Every body still gets its own contact test.
  A destroyed attacker cannot ram the
  ship. An enemy that survives can still kill it. The hit tolerances,
  three volley slots and normal fire limits are unchanged.
* Mode 3 states 5, 6, 7 and 17 run 1857 and 1F30 once from the dispatcher.
  State 5 retains its arrival gate at 122C. The full copy at 0244 and A702
  prepare the next list. No extra RAM, graphics or faster clocks are needed.
* Only the first signed steps at 19C7 and 19F5 change to -1 and +1.
  Subsequent acceleration entries and top speed are unchanged.

## Reproduction and limits

Run `python tools/test_input_latency.py` on the source-built Nova archive.
All 12 combinations of left and right turns, single and double shots, and
states 5, 6 and 7 reached sprite RAM on frame 1 with a free slot. The test
sets the double-shot flag for paired cases. Rapid presses fill the three
slots and the fourth press is rejected. In a separate state 7 screenshot
comparison, firing changed 33 pixels at the nose on the first rendered frame.

Run `python tools/test_collision_motion.py` for 468 moving-shot cases and
192 point-blank scenarios. The latter cover both collision phases, both
enemy pools, three angles, four radii, single and double shots, and controls
without fire. All 96 aligned shots killed the unarmored attacker and saved
the ship. At radius 50, just outside contact, the hit can occur on the next
regular projectile pass. Unopposed contact still killed the ship.

Five additional crowded-contact fixtures count actual calls to 59D7.
They include stale native views, an incoming actor and live private
attackers. Each pass must check projectiles exactly once. The fixtures
verify a miss, a kill, an armor hit, a surviving second attacker and
two separate volleys that destroy both attackers.

Run `python tools/profile_motion_budget.py --stage 49` to measure the
two CPUs under load. The `timing.ship_video` counters watch all 48 video
slots and track completion at the video CPU's 6710 write. Only live gameplay
with the arrival timer clear is sampled. The scanline check assumes an
upright display and the first visible row at 241 minus the sprite Y byte,
clipped to the active area.

The 15,000-frame difficulty 8 run on archive
`c87a50dc3fa4c9be3448d152f5fc93b75f369237f9e8a0230ccd77ac4f34526b`
tracked 35,964 ship pieces and 733 early launch requests in 8,991 live
updates. No sampled ship or launch writes were missing or late. The latest
video completion was 15.904 ms from main interrupt entry.

The overall timing test failed. One main CPU update took 17.308 ms against
the 16.500 ms deadline. There were no nested interrupts or unexpected
resets. These emulation results do not clear the hardware release restriction.
