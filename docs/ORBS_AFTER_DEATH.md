# Orb suppression after losing a life

After losing a life, that player's current stage cannot produce another
spinning-orb group. Eligibility returns on their next regular stage. A bonus
stage continues to have no orbs. The other player's stage state is independent.

The ordinary stage guarantee remains for a player who has not died on that
stage, including0/1/2 enemies remaining. A death cancels an outstanding request
through the existing respawn cleanup. Suppressed stages can finish normally.
The first two actual orb appearances after a death still use the original
placements, starting with the power-up group; later appearances randomize.
The appearance counter advances only when a group is really allocated.

## Existing-state ownership and control flow

Main-private961D belongs to the native32-byte stage state9600..961F. Death
saves this state to9620..963F or9640..965F, and1FCE restores the selected
player. It survives per-life2E10 setup. Native next-regular-stage0E11 clears
it; that path also handles loop boundaries and developer rack skips.

Before this change,091A incremented961D on death. Its only native reader,
35EC, tests zero/nonzero. Formation completion can separately assign4 through
35FA..3601 when all four launch groups were cleared. That means simply testing
nonzero would incorrectly suppress death-free waves.

091A now writes80, reserving bit7 as a saturated death marker. Its replacement
`LD HL,961D; LD (HL),80; LD L,0; DEC (HL)` occupies the original eight bytes
and retains native9600 life debit and saved flags. It is4 CPU cycles faster.
The native nonzero behavior at35EC remains. No additional RAM is allocated.

Scheduler2305 combines the existing91AE/9601/960E gates, then rejects961D
bit7 before requesting orbs. It retains the population limit17 and native
three-slot reservation. Its revised28-byte span moves the existing pending/
population helper one byte to2321;09B1 calls that address. Both helpers still
fit the original2305..2329 allocation. HL is scratch in the surrounding enemy
update contract. No actor counts are faked and no physical ROM expands.

The existing life reset still clears900F and930E through34F7. Native2E3E
clears924E, and2E51 clears960E; the separate stage marker survives both.
Native new-game/cold clears and per-player saves retain their ownership.
Scoring, graphics, sound programs, movement and existing orb shapes are unchanged.
Only the known unreachable/unused compensation operands may adjust native
integrity totals; all checksum algorithms and failure branches remain enabled.

## Verification

`tools/test_orb_stage_death.py` executes72 mapped-RAM lifecycle cases using
actual native death, save/restore, per-life setup, wave completion and stage
advance/allocation routines. It covers both players, alternating turns, last
life and255 lives, existing state0/4/80/FF, pending requests, an intervening
bonus stage, and24-stage wrap. Focused allocation calls declare completed
ship/formation entry in mapped test RAM; none of this is a shipping dependency.

`tools/test_guaranteed_spinners.py` covers5527 scheduler/pipeline cases per
source tree, including marker128/255 and ordinary native state0/1/2/4.
`tools/test_spinner_circles.py` retains the original placement/motion/geometry
checks. `tools/test_spinner_gameplay.py` runs ordinary inputs and a separately
seeded later-placement scenario, requiring no post-death same-stage groups,
verified death markers and stage clears, plus captions, music and actual bonus
awards. The rapid-clear integration scenarios cover0/1/2 ordinary enemies.
Canonical comparison, structural/unit checks, native integrity, NMI observations
and exact installed-archive equivalence remain required. Emulator evidence
alone does not establish physical-board safety.
