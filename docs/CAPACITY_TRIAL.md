# Fifteen movers and twelve enemy bullets: hardware trial

**Historical implementation:** the current source is now a separate
[13-mover/10-bullet trial](THIRTEEN_TEN_TRIAL.md). It shortens the actual update,
collision, copy and rendering work, rather than changing only admission.
The15/12 and admission-only results below remain failure evidence.

**Current update:** [adaptive combat stars](ADAPTIVE_COMBAT_STARS.md) and an
added-renderer offset correction now produce zero observed clipped gameplay
pieces in natural-start and late-wave tests. Timing still fails, at19.206706ms
in the late scenario. The initial iterations below remain historical failure
evidence. Their renderer began at0160 instead of0180; the first-slot-only
geometry fixture missed this. The current fixture checks every added slot.

**Experimental, not deployed or suitable to burn.** The source reaches the
requested15 moving records and12 enemy bullets using the original board's
mapped memory, populated ROMs and CPU clocks. It fails both frame deadlines
and regional sprite capacity. Normal deployment and physical release export
are blocked in `tools/project.py`. Your installed `gyruss.7z` was not replaced.

This tests an implementation, not an immutable hardware maximum. It does not
prove that a more efficient15-mover design is impossible.

## Executed iterations

All three configurations retain the full15-record allocation, update/collision
scans and expanded graphics copy. The admission limit controls how many of the
five extra records may start attacks. It is not a comparison with an otherwise
unchanged11- or13-slot engine. Enemy bullets remain capped at12 in every trial.

| Admission ceiling | Observed occupied movers | Observed live enemy bullets | Largest gameplay NMI | Largest NMI including startup | Deadline failures observed |
| ----------------- | ------------------------ | --------------------------- | -------------------- | ----------------------------- | -------------------------- |
| 10 + 1            | 11                       | 12                          | 16.921224 ms         | 17.443685 ms                  | 2                          |
| 10 + 3            | 13                       | 12                          | 17.860026 ms         | 17.860026 ms                  | 83                         |
| 10 + 5            | 15                       | 12                          | 19.390951 ms         | 19.390951 ms                  | 331                        |

The deadline is **16.5000165 ms**, measured from main NMI entry0103 to return01A8.
The full trial also recorded four nested NMI entries. Increasing the clocks,
allowing slowdown or skipping collision frames would violate the hardware goal.

These are difficulty8, native255-lives-DIP, real directional/fire-input runs,
using the existing developer selector to reach board17. The full trial ran
15,000 frames, including board18, a chance stage, eleven deaths, four native
round-check returns and no unexpected resets. Its five recorded advances include
the developer jump; they are not five naturally completed waves. The smaller
trials ran24,000 frames and failed to reach the challenge stage. None passes
the complete gameplay scenario. Different admission limits also change legal
refresh-register bullet-speed samples and subsequent gameplay, so the timing
differences are not controlled per-enemy marginal costs.

The live raster audit separately finds clipped added mover and bullet views.
It records82 added-mover and157 enemy-bullet visible queue-tail occurrences,
plus330 decorative-star tails. These are repeated piece/queue occurrences,
not239 distinct enemies or unique frames.
The queue format and its native23/41/41/23 regional clamps are unchanged.
More record storage does not increase those regional capacities. Clipped native
one-pixel stars are classified separately; added projectile/actor ranges never
receive a decorative-star exemption. Exact counters and source/package bindings
are recorded in [CAPACITY_TRIAL_RESULTS.json](CAPACITY_TRIAL_RESULTS.json).

## What was implemented

Five ordinary attackers transfer from the existing36 parked identities into a
private pool. They execute the native dispatcher, movement, firing, animation,
death and award paths. Original entry/orb/asteroid ownership stays in the first
ten slots; the trial does not add five enemies to the36-target total. Extra
attackers do not decrement an entering formation's clear-bonus counter.

Twelve enemy-shot records use the native velocity update and hit tests. The
stage allowance becomes `ceil(native allowance * 1.5)`, capped at12; the
population cap becomes `3 * (37 - population)`. Original cooldown, firing gates,
target spread and100–133% inward travel speed still apply. A12-shot pool is
not twelve shots guaranteed on every board. Player fire remains three volleys.

| Allocation | Trial address range | Ownership |
| ---------- | ------------------- | --------- |
| Five extra logical movers | `9E00..9E4F` | Five16-byte native records |
| Twelve enemy-shot outputs | `9E50..9E7F` | Twelve4-byte views; relocated away from native death particles |
| Five extra paired mover outputs | `9E80..9EA7` | Five8-byte views |
| Extra allocation request pointers | `9EA8..9EAB` | Logical/output selection handshake |
| Enemy-shot logical starts | `9330..93E0` | Twelve16-byte strides; new starts93B0/93C0/93D0/93E0 |
| Z80 helper code in mapped RAM | `9A00..9AFF`, `9B68..9BFF`, `9EB0..9F17` | 512 bytes, avoiding warning/score/vector state |
| Appended shared outputs, each bank | `0180..01D7` | 88 bytes after the native312-byte copy |
| Z80 payload stored as raw Konami ROM data | `F800..F9FF` | Copied by the actual board CPUs before main NMI |
| Konami extra conversion/queue code | `F747..F7FF`, `FA00..FB61` | Original geometry, full high-page indices and optional-star admission |
| Konami diagnostic compensation | `FC00..FFEF` | Preserves physical16-bit sumFEE8; vectors unchanged |

All four gameplay CPU chips change. Each remains8 KiB. The graphics/PROM,
sound programs, hardware sprite RAM, CPU types and clocks are unchanged by the
capacity trial. Main Z80 stays3.072 MHz and Konami-1 stays1.536 MHz, as configured
in the pinned [MAME driver](references/mame/gyruss.cpp). There is no runtime
Lua injection, emulator patch, extra mapped memory, enlarged chip or bypassed
integrity check required by the shipping image format.

The native shared-ready handshake also services a main-only warm reset. A
relocated paired converter retains native trigonometry and fixes page1 queue
indices. Its physical opcode encoding is generated from explicit opcode and
operand declarations; payload bytes and operands remain unencrypted data.

## Validation and remaining work

The exact packaged trial passes source assembly, chip/layout/native-integrity
guards and MAME boot smoke. Focused fixtures pass10,833 checks, including all
five added movers hit by single/paired player fire, ship collisions, identity
transfer, twelve bullet updates and hit/miss collisions, population caps,
cleanup preserving scores/code, cold boot, main-only warm reset, and448 native
versus relocated converter comparisons across both shared banks.

Before expansion, the newly observed17.224935ms baseline transition was traced
to ring-coordinate reconstruction. An equivalent ordered-LDI loop retains all
36 destinations and reduces that ten-mover/eight-bullet scenario below the
deadline. Its survival fixture passed23,336 checks. That baseline fix does not
make the expanded trial pass.

Do not spend a full release-regression run on this known failing design or
claim that the focused fixtures validate every mode. RAM ownership across all
diagnostics/turns, full lifecycle/score/orb regressions, high-loop maximum-density
tests, input response and physical board timing remain release requirements.
Older fixtures using9E00 as a test stub or assuming eight bullets/9918 views
must be adapted before they can validate this layout.

The next useful experiment is five cheaper bounded attackers, plus a conservative
regional sprite-admission policy. Simply copying five more native dispatchers
is too expensive in these measurements. Twelve bullets alone have not been
isolated from the expanded-copy/collision overhead here, so their independent
safe limit remains unknown. No higher counts are justified by these failures.

Reproduce the current13/10 candidate locally (these commands no longer build15/12):

```powershell
.\build.ps1 -SkipDeployment
python -m unittest discover -s tests -p test_capacity.py -v
python tools/test_capacity.py
python tools/profile_object_pools.py --stage 17 --raster
```

The profile command records failures as measurements; inspect `scenario.passed`,
`pools.nmi_overruns`, nested NMI and raster counters. A zero process exit from
that measurement command is not approval to deploy. To repeat the smaller
historical admission-only iterations, restore the preserved15/12 source first,
then change only its `CAP_ADMISSION_LIMIT` to1 or3 and rebuild. Changing the current
three-record loop to5 would exceed its reviewed active layout. Do not use0:
`DJNZ` would wrap.
Local candidate archives and before/after snapshots are retained under
`src/gyruss-nova/build/capacity-experiments/` and
`build/capacity-timing-fixed-baseline/`; they are ignored generated artifacts.
The committed evidence contains no supplied ROM payloads.
