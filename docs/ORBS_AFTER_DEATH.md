# Double-shot recovery after the first death

The first respawn on a regular wave gets a fresh three-orb group. The
middle orb can release the double-shot pickup. The player still has to
shoot it and collect the satellites. The second death ends orb eligibility
for that player on that wave.

| Deaths this wave | 961D in hex | Orb request | Deathless survival award eligible |
| --- | --- | --- | --- |
| None | 00 or formation value 04 | Yes | Yes |
| One | 80 | Yes | No |
| Two or more | C0 | No | No |

## Stage and life state

The death handler at 0917 calls 5A4A, which finishes at 2AA7 with HL
pointing to the formation streak at 961E. At 091A, DEC L selects 961D.
AND 80 discards any formation value. SCF and RRA at 164A set bit 7
and copy the old bit 7 into bit 6. Repeated deaths leave C0 unchanged.
Execution falls through to the existing life debit at 164C. Its zero
flag still determines game over.

The per-player save includes 961D. The other player restores their own
value through 1FCE. Regular stage setup at 0E11 clears the byte. The
nonzero test at 35EC and the deathless score test at 5145 retain their
original meanings.

On any loss, 4AD2 clears the power-up and per-life group counter. Respawn
setup clears stale requests at 924E and the group flag at 960E. The
scheduler at 2305 now checks bit 6. The first respawn uses the usual
entry and population checks, including zero or one enemy remaining.
Pending requests still hold wave completion until slots are available.
No additional RAM, actor slots or per-frame scans are needed.

## MAME coverage

- `tools/test_orb_stage_death.py` follows deaths, player saves, restores,
  and new lives through 168 cases. It runs the middle orb through its
  approach and orbit, invokes its hit handler and steers the ship to
  collect the satellites. It checks actual double shot before the next
  death, then checks suppression, stage advance and eligibility reset.
- `tools/test_guaranteed_spinners.py` checks the scheduler, busy slots,
  pending requests, low populations and bonus exclusion.
- `tools/test_spinner_circles.py` checks layouts, motion and power-up types.
- `tools/test_spinner_gameplay.py` observes normal play and two seeded
  layouts. It checks one group per eligible life and no third group.
- `tools/test_guaranteed_orb_gameplay.py` reduces the enemy population in
  live gameplay. Its extra one-enemy run waits for a real first death,
  then checks for exactly one replacement and normal wave completion.
