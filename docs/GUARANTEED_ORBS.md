# Required orb appearance on regular waves

Every regular combat wave now includes its three-orb group, even if the player
destroys every ordinary enemy or leaves only one or two. Once the opening
formations finish and at most17 ordinary enemies remain, the game requests the
orbs. The wave cannot end while that request is pending. It waits for the same
three native actor slots to become free, then creates the group normally.

Challenge waves retain their bonus-stage behavior. The existing placement rule
also remains: the first two appearances of a life have original movement;
later groups use random positions at least90 degrees apart. Power-ups, score
values, sound, object capacity and the native orb entrance/departure are unchanged.

## Why the original skipped them

After22F3 updates the enemy population,2305..2329 originally required all of:

- Frame9400 divisible by128.
- Opening formations9601 complete.
- Population9605 between3 and17.
- Suppression/death state961D below2.
- No previous group960E in this wave/life setup.

961D increments after a death at091D and can also be assigned a value>=4 at
35EC..3601 based on935D after the opening formations. Its full set of gameplay
meanings is broader than simply a death count. The new scheduler no longer
uses it to suppress an orb group.

There were two additional zero-enemy problems.3257 returned immediately on
9605=0 before servicing924E, and wave completion09B1 checked only9605, allowing
the wave to finish while a request was pending.

## In-place changes

2305 now checks91AE to exclude challenges,9601 for completed formations,960E
for an existing group and9605<18. It sets924E every eligible frame. The lower
population threshold, periodic timer and suppression gate are removed. The
upper threshold retains the original maximum population after spawning:20.

The unused end of that same37-byte scheduling span holds2320, which returns
`9605 OR 924E`.09B1 calls it before its existing AND/RET. This prevents the
wave-end countdown918E from advancing while a group is pending, without
inventing a population or changing enemy counts. HL is scratch here;09C5
reloads it before use. The game-mode return continuation4B7C does not consume
incoming HL on the gameplay path, and0192's sound work initializes HL before
the NMI restores the saved register banks.

3257..3262 now handles924E before its zero-population return.3481 still requires
9070/9080/9090 to be free. If occupied, its native3280 fallback limits ordinary
formation attacks to six other slots while924E is set, so it does not continually
refill the three reserved slots. Allocation clears924E, increments960E and adds
the actual three actors to9605. After they finish, normal completion resumes.

There are no new ROM/RAM/object allocations. Changed spans are09B1..09B3,
2305..2329 and3257..3262, plus the existing discarded-load compensation operand
5FB0, nowCE. The read remains immutable low ROM00CE, followed by LD A,5A.
No native integrity routine or failure branch changes. Known protected ranges
and the borrowed3504 player-shot count remain unchanged. Canonical readable
reconstruction preserves the preceding source-built CPU output exactly.

## Regression evidence

`tools/test_guaranteed_spinners.py` executes actual packaged canonical/Nova
code in mapped-RAM fixtures. It covers3735 cases per tree: populations0/1/2/3/
17/18/36, all128 frame phases, suppression values0/1/2/4, entry/group/challenge
gates, a busy-slot retry, pending-request wave blocking and normal completion
after the group. It reproduces the canonical skip and requires Nova allocation
in the corresponding eligible cases.

`tools/test_guaranteed_orb_gameplay.py` uses declared actor-removal fixtures
to leave0,1 or2 enemies in separate native gameplay runs. Each must observe
the actual group and subsequent wave completion. These fixtures alter mapped
test RAM only; none is packaged or required by the ROM.

`tools/test_spinner_gameplay.py` also watches ordinary real-input play, requiring
every completed regular wave to have spawned an orb group. Its separate seeded
placement scenario retains the existing death/spacing coverage. At the native
stage-advance event, use the stage cycle to classify challenges: handler0C30
has already cleared91AE before the later advance, so reading that flag there
would falsely report a missing orb on a challenge wave.

Also run canonical/Nova difficulty1/5/8 multi-wave scenarios, original orb
placement/geometry, firing/travel, title/start, structural/unit and exact
installed-package checks. Recorded results are in GUARANTEED_ORBS_VALIDATION.json.
These observations do not constitute exhaustive physical-board validation.

The three rapid-clear runs each completed five waves, including challenge
entry and four delayed-check returns, with zero unexpected resets. Ordinary
observer-only play completed three regular waves with no missing group; the
separate placement-seeded run checked four regular waves. Difficulty1/5/8
scenarios all passed for canonical and Nova.26 structural/unit tests passed.
