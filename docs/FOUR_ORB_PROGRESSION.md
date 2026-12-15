# Per-life spinning-orb progression

| Appearance in the current life | Orbs | Placement |
| --- | --- | --- |
| First | 3 | Original player-relative entrance; middle power-up orb |
| Second | 3 | Original tight group |
| Third | 3 | Random anchor and unequal gaps of at least90degrees |
| Fourth and later | 4 | Random anchor; exactly90degrees between adjacent orbs |

The four positions are a, a+64, a+128 and a+192 in the game's256-unit circle.
All four share the same radial approach and rotation, so the spacing remains
exact throughout entrance and circling. Their individual spinning graphics,
departure route, lifetime, sound and existing score values remain native.
Separation does not constrain their later departure paths.

The fourth orb repeats the third orb's existing award for the current power-up
state. The original table has five rows, covering three unpowered and three
powered awards with an overlap. Its old fourth-powered lookup ran past the
table into code.2B03 now clamps the hit index to2 before adding930E*2. The
first three awards, table bytes, native hit counter and score-command queue
remain exact.930E is0/1:22C9's native setter stores1, death/init clear0.

Death clears both the per-life progression and power-up state. No group
reappears on the same stage after death; the next regular stage starts again
with the original three-orb/power-up group. Chance stages never request orbs.

## Existing hardware allocation

The fourth orb uses primary actor9060 and its existing output shadow9838.
2339 already updates ten primary pairs, including2374/2378's explicit9060/
9838 dispatch. Normal groups keep9070/9080/9090 and9840/9848/9850. The four-orb
initializer checks9060 as well as those three records before writing any of
them. It neither overwrites an active enemy nor increases the record pools.

When924E requests a group,32D2 now permits only five ordinary attack slots,
9010..9050. This reserves9060..9090, including during a busy-slot retry.
That conservative reservation also applies to earlier three-orb groups while
pending. Once allocated, native ordinary release resumes and skips occupied
records. The scheduler's existing-population ceiling remains17; the actual
post-spawn count is therefore at most20 for three or21 for four. Native
ordinary release already handles21 below its22-enemy density threshold.
No fabricated population is used to hold the stage open.

Four equally spaced orbs have the same minimum90degree gap as the previous
three-orb layouts. The existing source-built native-table proof covers all
entry/orbit radii, all angles and every allowed pair: the16x16 footprints have
at least17pixels separation on one axis. Four such orbs can place at most two
orb footprints on one upright scanline, just as before. Actual renderer/NMI
tests complement these bounds; they do not prove physical-board timing.
Approach gives every orb attribute08. In orbit,304B/30C4's ordinary/power-up
templates have the same centering bit4, retained by the common FC/FE step;
the native4pixel centering shift is therefore shared rather than reducing
one orb's separation from another.

## Source and register contracts

900F now saturates at3:0/1 select original groups,2 selects random three,
and3 selects random four.3481 uses a bounded three/four-record loop. Actor+06
is its angle and+07 its approach/turn shape until native474F overwrites them.
Only identity1 selects power-up handling. The additional identity3 follows
the same ordinary branches as0/2 in473C,4766 and2B96; route9 converts every
non-power-up identity to2C before departure. Existing award paths are retained.

3503 adds initialized countC to9605.3504 remains03, now the harmless INC BC
instruction, because player-shot allocation2008 borrows that byte as its
three-slot limit. BC is scratch on return;2190 and subsequent object work
initialize their own consumed counters/indices. Sound5D3F preserves BC/DE/HL
and is called only after all required slots are free.

The previous stores926E/927E are removed. All three live anchor reads were
already replaced by actor+06. The source-built program has no remaining
direct or word-spanning read of926D..927F and no DD/FD-indexed+0E consumer.
These writes supplied no current behavior.928E still has its native2B04
consumer and is cleared exactly as before.

The now-unused autonomous-vector trampoline4AD2..4AD9 had no remaining
references after4ECB's direct selector optimization. Its already-owned bytes
now hold the seven-byte life-reset helper;0911 calls4AD2. The draw loop ends
at4AD2, and both its per-frame work and the direct4ECB selector remain exact.
No additional ROM, RAM, graphics code, sprite record or chip is allocated.

## Integrity and verification

Native46D4 still requires XOR34A3..35A2=ED and retains its failure branch.
Unreachable34FE balances that XOR. The unchanged4683..4782 handlers retain
427A's sum-derived state. The build also preserves the native full-program
sum using the audited discarded low-ROM read at5FB0. No integrity check is
bypassed. Changes are confined to source-built main Z80 chips1/2/3; sound,
Konami-1, graphics and PROM chips stay unchanged.

Focused packaged-code fixtures cover all four progression states, both
power-up states, exact quarter-turn spacing through approach/orbit, native
departure, actual population3/4, each busy reservation, the sixth-slot refill
trap and native completion. Lifecycle fixtures start from counter3 and
exercise death/save/restore/next-stage paths for both players. Gameplay tests
keep an observer-only run and separately declared counter2/counter3 seeded
integration runs, including the return to original groups after death.
The counter3 scenario additionally writes9000=F0 once after30 observed
four-orb frames, then requires native death/reset and a subsequent original
group. This is declared test input, never a shipping ROM dependency.
The award fixture also runs native foreground score processing for all256
prior counter values, both power states and both players:1,024 actual BCD
score commits, with the other player's score unchanged. Canonical first-three
award cases supply the native comparison.
Structural and emulator evidence is recorded with the tested package before
normal deployment; it is not a claim of physical-board readiness.

The final source/package identities, negative score-chain reproduction and
completed regression reports are recorded in
[FOUR_ORB_PROGRESSION_VALIDATION.json](FOUR_ORB_PROGRESSION_VALIDATION.json).
