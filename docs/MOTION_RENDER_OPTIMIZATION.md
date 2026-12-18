# Motion rendering optimization

This change reduces repeated sprite painting within a real frame. It retains
complete native movement, route/turn timers, enemy fire opportunities and
collision processing. The workbook and13-mover/10-bullet limits are unchanged.

## What changed

Special chance art rewrites all four glyph/color fields from the current
position. Its intermediate state1 paints can be omitted because the final
subtick overwrites them before the hardware consumes the sprite output.
Normal art keeps every native eight-phase update: its intermediate paint may
be the only matching phase. Route transitions and the state4 exit still paint.

3171 retains its batch/art selection. Its special-art branch enters51F2;
only an intermediate tick whose state remains1 returns early. The helper
still uses the normalized native planet adapter4F3F and original3181 table.
SPEED_EXTRA9E41 is now a boolean,0 for the final tick and1 for earlier ticks.
The actor activity check also takes fewer instructions for activeFF actors.

Boot-only vector stores were inlined at the same assembled size. Supplying
the outer count in PROG_INIT lets the vector factory finish within4F70..7F,
freeing the old51F2 continuation for the rendering helper. Reserved retired
vector-cache bytes9F18/19 no longer need clearing. All256 expanded vector
words remain native-sized; no new chips, RAM allocations or CPU clocks.

## Identical workload comparison

`tools/benchmark_motion_render.py` executes the same1152 declared actor
fixtures in the prior and current source-built complete archives. It compares
all24 actor/view bytes, covers six planets and both art modes, and measures
only the actor wrapper, not an entire game frame. All outputs match.

| Art | Entry / Bonus | Combined movement | Mean before | Mean after |
| --- | --- | --- | ---: | ---: |
| Normal | 100 / 100 | 100% | 354.085 us | 349.854 us |
| Normal | 125 / 150 | 187.5% | 621.358 us | 613.424 us |
| Normal | 150 / 175 | 262.5% | 852.987 us | 841.878 us |
| Special | 100 / 100 | 100% | 473.063 us | 488.688 us |
| Special | 125 / 150 | 187.5% | 847.402 us | 732.218 us |
| Special | 150 / 175 | 262.5% | 1168.264 us | 940.959 us |

At262.5%, special-art actor time decreases about19.5%. At100%, the extra
check costs15.625us per special-art actor; that tradeoff is recorded rather
than calling every path faster.

## Validation and limits

The expanded motion test passes505 paths and2,164,463 checks, including all48
routes, both chance art modes, all six exit renderers, delayed starts, route
terminators, eight attacker states, all13 slots and real-frame firing.
Capacity fixtures pass144,855 checks; progression passes138,142 checks;
collision fixtures pass350 cases; entrance-origin checks pass19,968 cases.
Structural assembly/integrity/member checks pass. Routine package smoke was
skipped as requested.

The legacy `test_copyright.py` native-region assertion still fails on the
prior life-HUD command change. Its05F7..0684 bytes are identical in the before
and after packages for this optimization. This historical fixture failure
is not treated as a successful check.

Live loop3/4 runs use original clocks and unchanged workbook settings. Random
play diverges when CPU completion timing changes, so those runs describe
observed peaks rather than identical workloads. Nested NMI latency is recorded
separately from single-entry latency. See the bound results JSON for both.
Remaining over-budget frames mean this build is not validated for hardware;
deployment and physical export stay blocked. The installed MAME archive was
not replaced.

## Observed live peaks at the workbook settings

| Start board | Regular before | Regular after | Chance before | Chance after |
| --- | ---: | ---: | ---: | ---: |
| 49 / loop3 | 22.729ms | 23.809ms | 23.742ms | 21.499ms |
| 73 / loop4 | 23.941ms | 23.882ms | 23.688ms | 21.322ms |

These are single-entry peaks in separate15000-frame runs, not frame-for-frame
replays. They show the chance improvement and the unresolved regular workload;
they do not show universal improvement. Both current runs had zero resets.
The full outer NMI peaks including nesting were still worse; the JSON retains
them and the over-budget counts. The [speed ceiling trials](SPEED_BUDGET_CEILING.md)
measure separate100/125/150% chance candidates with regular movement held100%.
