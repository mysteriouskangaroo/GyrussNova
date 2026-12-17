# Investigating fifteen independently moving enemies

**Executed follow-ups:** the15/12 prototype failed the16.5000165ms deadline;
later adaptive stars/renderer fixes removed observed clipping but still reached
19.206706ms. The current source is a separate
[13-mover/10-bullet trial](THIRTEEN_TEN_TRIAL.md), with reduced actual work.
Historical11/13 admission-only tests retained full15-slot scans. See
[Capacity trial](CAPACITY_TRIAL.md) for those allocations and failures.
The investigation below remains historical evidence.

## Subsequent survival-wave trial

The user chose the survival implementation within existing pools. It reserves
one of the original ten moving slots for center attacks during six-enemy
entries, with36 ordinary identities total. It does not implement15 movers.
See [Survival waves](SURVIVAL_WAVES.md). The measurements below remain the
historical read-only feasibility investigation, not validation of the new wave.

## Conclusion

Fifteen actors is an architectural possibility on the existing board, but
**extending the present ten-actor code unchanged is not supported by the
timing evidence**. RAM and sprite addressing do not impose a ten-enemy
hardware limit. The substantial obstacles are processing time, regional
sprite congestion, and assumptions spread across the original program.

The most promising approach for the requested center attackers is to retain
the original ten actors and add a separate five-actor pool with bounded,
less expensive movement. That would be fifteen independently moving actors,
but the extra five would initially have fewer behaviors than the original
route/attack dispatcher. This is a design recommendation, not a completed
or hardware-validated implementation. A fully general fifteen-actor pool
would require more optimization and measurement.

No gameplay source, ROM image or installed archive was changed for this
investigation. The new observer ran against the existing source-built Nova
package on difficulties 1 and 8, with real coin/start/movement/fire inputs.
It never writes game RAM, ROM, registers or clocks. Evidence is retained in
`FIFTEEN_ACTOR_FEASIBILITY_EVIDENCE.json`; reproduce with:

```powershell
python tools/profile_enemy_capacity.py --difficulty 1
python tools/profile_enemy_capacity.py --difficulty 8
```

## Measured CPU costs

Both runs completed 15,000 frames, five actual wave clears and four round
integrity returns, with no resets or nested NMI. They included a chance
stage, player deaths and a peak of eight live enemy bullets. These are early
game samples; neither is an upper-loop or maximum-density fifteen-actor test.

| Measurement | Difficulty 1 | Difficulty 8 |
| --- | --- | --- |
| Completed primary-update calls measured | 125,882 | 125,035 |
| Largest measured primary-update pass | 5.792 ms | 5.884 ms |
| Largest gameplay NMI in the existing scenario | 15.291 ms | 15.372 ms |
| Largest NMI among frames with ten occupied slots at NMI entry | 15.082 ms | 15.372 ms |
| Largest update-only projection in that ten-occupied group | 18.296 ms | 18.034 ms |
| Ten-occupied frames whose projection exceeds the deadline | 70 / 1,561 | 97 / 1,408 |
| Actual frame deadline | 16.5000165 ms | 16.5000165 ms |

The observer times each real `2518` call through its stack-selected return,
including the conditional tenth tail call. All calls paired correctly. These
times include the actor's movement, animation, firing attempts and related
work, but exclude its caller's IX/IY setup. They do not estimate cost from
host emulator speed.

For each sampled frame with active actors, the projection adds five copies
of that frame's average nonzero-actor update cost to its measured NMI time.
It is a **cost-sensitivity calculation**, not fifteen executed actors. It
omits new collision scans, copy and Konami work; it also does not model
changes in shared firing cooldowns or behavior mix. It is not a lower bound
for every implementation and cannot prove a fifteen-actor image fails.
Nevertheless, it shows why five unmodified additional dispatcher updates
cannot be assumed to fit. Inactive calls cost only about 11.068 us, so five
allocated but inactive records are a very different case from five attackers.

The largest NMI overall was 16.243490 ms during initialization. It should not
be mistaken for a measured fifteen-enemy gameplay limit or treated as the
remaining budget in every live frame.

## Storage: why a separate pool is preferable

The existing primary logical records are `9010..90A0`, with eight-byte output
shadows `9810..9858`. Straight extension to fifteen would use `90B0..90F0`
and `9860..9880`, which already belong to background-formation objects.
Moreover, eight-byte extended shadows would overlap pairs of four-byte
background shadows. Changing an update count would corrupt live state.

Several logical-record tails are also unrelated global state, rather than
private bytes available for arbitrary new fields:

| Example | Existing owner |
| --- | --- |
| `90BE` | Shared enemy firing delay, tested at `2BCF`, written at `2CF9`, decremented at `16C8` |
| `90CE` | Player fire edge history at `1F43` |
| `90DE/90EE` | Timed event setup/refresh in `1686` |
| `90FE` | Ordinary attack release timer at `3272/3342`, decremented at `16D0` |

Repurposing five background records is therefore not just moving five byte
arrays. A separate pool avoids these aliases and preserves all 36 potential
background target identities.

**Later allocation change:** eight-character scoring now occupies `9B30..39`
and `9B40..67`. The candidate below is historical and overlaps live score
state; it is not a usable current allocation. See
[Gameplay object pools](GAMEPLAY_OBJECT_POOLS.md).

Five full logical records plus normal paired output shadows require
**80 + 40 = 120 main-RAM bytes**, before any scheduler metadata. The mapped
main work RAM is `9000..9FFF`. A candidate layout to audit is logical
`9B30..9B7F` and output `9B80..9BA7`, immediately after the currently allocated
warning state `9B00..9B2F`. It is not allocated by this investigation.
No direct canonical references to that candidate region appear in the
current instruction listing; that is not proof of freedom from computed
accesses. Cold `301B` clears `9800..9FFF`, but native new-game/death clears
do not automatically cover new actors there. Foreground stack starts at
`9800`; the NMI stack starts at `A000` and grows down. Establish computed
access and stack high-water ownership across all modes before using it.

The additional five eight-byte outputs also require **40 bytes in each
shared sprite bank**, or 80 shared-RAM bytes in total. One addressing
candidate is bank-relative `0180..01A7`, corresponding to Konami
`6180..61A7` and `6380..63A7`. The current copy writes through relative
`0157`; the Konami auxiliary mirrored outputs reach `0177`. This candidate
is above both and below the next `0200` bank boundary. It still needs a
complete ownership audit, including direct-output diagnostics and all modes.

The queue can represent those offsets: `0180/4 = 60h` through `69h` fit its
eight-bit indices. However, simply calling `F2DC` on the new addresses is
wrong: its primary low-byte-derived indices lack the extra `40h` needed for
the `+0100` part of the bank offset. A new conversion/queue pass must encode
the full offset correctly. The existing coordinate trigonometry is reusable.

## Rendering is the other important limit

Five normal paired actors can add **ten 8x16 pieces** to a scene. Retain the
native 48 resident hardware records and raster reuse; do not expand the
physical sprite pool. The current per-region count clamps are
`23/41/41/23` pieces, and each bucket has only 64 bytes including its count.

The observer sampled raw counts immediately before `F135/F202` clamp them:

| Raw queue observation | Difficulty 1 | Difficulty 8 |
| --- | --- | --- |
| Maximum counts by ascending bucket address | 28 / 50 / 42 / 20 | 25 / 48 / 44 / 29 |
| Queue builds with at least one count above its clamp | 146 / 28,306 | 126 / 28,092 |
| Maximum sum of all four raw counts in one build | 70 | 70 |

Per-bucket maxima are from different builds and must not be added together.
The existing count clamps already activate in these scenes. This measures
queue truncation, not whether every truncated piece would have been visible
on the final upright screen. It does mean there is no demonstrated free
ten-piece regional budget for new center enemies. A center cluster is
particularly relevant because it concentrates pieces rather than spreading
them across the raster.

Increasing clamp values is not an established fix: it does not create extra
resident hardware records or more raster time. Queue overflow must also be
prevented before append, not after all objects have been queued. Renderer
instrumentation must compare planned visible pieces with actual emissions,
including their scanlines, before approving increased density.

The source-built Konami image contains 2,217 physical `FF` bytes at
`F747..FFEF`, before the vector area. This is a candidate area for a compact
conversion pass, not an established free-code allocation: audit control flow,
data readers and the native diagnostic checksum before using it. Any Konami
change needs correct opcode-only physical encryption and a validated 6809
assembly/encoding workflow. The current SjASMPlus tool assembles the Z80 and
physical DB declarations; it does not assemble 6809 mnemonics. All work must
still fit the same populated 8 KiB chip. More Konami work also consumes its
raster time; moving work to that CPU does not make it free.

## Required integration work

| Area | Relevant existing sites and required change |
| --- | --- |
| Update/phase assignment | `2339..23AD` explicitly update ten actors. `1749..175C` assign record phases. Add five private records with staggered phases and a bounded update path. |
| Formation scheduling | `3530..357C` initialize the original batch and `35CA..35DE` wait for its ten slots. Keep center attackers outside that batch's release barrier. |
| Population and completion | `22F3` rebuilds `9605` from both existing pools; `913E` counts primary actors. Count new actors exactly once without blocking unrelated launches or losing wave completion. |
| Player body collision | `5943..599C` scan ten or nine, depending on the special owner of `90A0`. Add the separate pool without changing that ownership rule. |
| Player-shot collision | `5B53/5B66` select ten-actor scans through `5B79/5BC3`. New actors otherwise become unhittable; preserve paired-shot behavior and score queues. |
| Scoring/identity | Existing `+09` identities select artwork, formation return slots and special scoring. Use valid target ownership; an eleventh RAM slot is not a new species ID. Preserve awards, extra lives and native score accounting. |
| Death/turn/cleanup | `08E3` waits on ten actors; `0E43`, `2E96`, `4EB0` and diagnostics clear fixed regions. Add new-pool cleanup at the correct lifecycle boundaries, including two-player turns and attract. |
| Output handshake | Preserve the existing 312 copy bytes and ordering. An additional 40-byte transfer is needed if using normal paired output. Forty unrolled LDI transfers alone cost 640 T-states, about 0.208 ms, before setup/loop overhead. Include this in the existing main/sub handshake deadline. |
| Konami conversion/output | `F589/F2DC` handle the ten primary inputs. Add a correctly indexed pass, preserve both buffer parities, and prove no raw bucket overflow, dropped visible pieces or late raster writes. |

The new pool need not imply five extra targets per wave. The first experiment
should keep total wave population within existing rules by assigning some
of the wave's existing targets to center attacks. Adding targets on top of
36 affects density-based attack/fire calculations and completion assumptions;
it requires a separate rule decision and audit.

## Recommended implementation experiment

1. Prove ownership of the proposed main/shared RAM and code space across
   boot, attract, both players, death, all transitions and diagnostics.
2. Add a separate bounded five-actor controller and collision coverage,
   starting with cheap outward/spiral motion. Keep the current ten-actor
   formation controller, firing pool and hardware clocks intact. Do not use
   slower logic ticks or missed updates as the cost of higher concurrency.
3. Admit extra actors only within explicit CPU and raw sprite-region budgets;
   avoid synchronizing five expensive firing initializations. First measure
   one, then three, then five extras alongside full ten-actor formations.
4. Test exact source-built packages over every formation/bin/direction and
   higher-loop speed, with paired player fire, enemy bullets, special objects,
   explosions, death and two-player transitions. Trace main NMI and Konami
   raster completion; inspect actual visible sprites and input response.

Only a successful fifteen-actor candidate under those conditions would
support an emulator-tested fifteen-actor claim. Physical-board validation
remains necessary before calling that density suitable for EPROM use.
