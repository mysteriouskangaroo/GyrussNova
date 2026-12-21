# Checksum compensation for all supported tuning values

Valid spreadsheet edits must not fail just because the physical diagnostic
checksum needs a different adjustment. The build now has 257 adjustable bytes
in existing, non-executed padding inside the same 8 KiB Konami chip. The native
checksum algorithm, expected sum `FEE8`, failure paths and vectors are unchanged.

## Why the previous build failed

The original adjustment area, `FF54-FFEF`, contains 156 bytes. Their sum can
range from 0 to `156 * 255 = 39,780`. A 16-bit checksum can require any correction
from 0 to 65,535. These ranges do not match. The latest valid tuning table
required a correction of 64,566, so the previous implementation correctly
rejected its image but could not finish the requested build.

This was a build-system limitation, not an unsupported tuning value, an
oversized program, or evidence of gameplay slowdown.

## Existing padding used by the repair

The additional 101 bytes were already fill between source-defined helper
routines. They are outside all bootstrap source pages. No routine, instruction,
table, chip, RAM allocation or entry address moves.

| Additional adjustment bytes | Count | Control-flow / data boundary |
| --- | ---: | --- |
| `F779-F78F` | 23 | Follows the bootstrap's unconditional jump at `F776` to native foreground `F0B6`. |
| `F7AA-F7BF` | 22 | Follows the converter's unconditional jump at `F7A7` to `FA00`. |
| `F7FF` | 1 | Follows the six two-byte bootstrap source pointers at `F7F3-F7FE`. The selector returns at `F7F2`; requests 1-6 read only those six entries. |
| `FAAA-FAAF` | 6 | Follows the relocated paired converter's unconditional backward branch at `FAA8`; its targets remain in the converter. |
| `FAB7-FABF` | 9 | Follows the queue-store helper's return at `FAB6`. |
| `FAD4-FADF` | 12 | Follows the wrapper's unconditional jump at `FAD1` to native auxiliary processing at `F63B`. |
| `FAFB-FB0F` | 21 | Both star-admission outcomes return or jump; the final jump is at `FAF8` to `F463`. |
| `FB2D-FB33` | 7 | Both second-bank admission outcomes return or jump; the final jump is at `FB2A` to `F482`. The remaining fill through `FB4F` stays outside compensation. |

Together with the existing 156-byte tail, `257 * 255 = 65,535`. Every possible
16-bit adjustment is representable. The algorithm starts with all adjustment
bytes at 255 and distributes the required decrement over those 257 bytes.
It changes assembly declarations and reassembles; it never patches a binary.

## Source and build guards

- `tools/capacity.py` owns the exact extra ranges and emits symbolic byte
  declarations only in their reviewed fill gaps. A helper growing into a gap
  fails generation or its assembly assertions.
- `capacity/checksum-extra.asm` defines the 101 generated values with `EQU`;
  it emits no bytes when included before the chip's `ORG`.
- `capacity/checksum.asm` retains the original 156-byte tail.
- Structural validation checks the terminal instruction or exact pointer table
  before every extra range, all emitted extra values, the physical `FEE8` sum,
  native diagnostic code and unchanged vectors.
- The compact tuning table at `FD00-FD83` and raw bootstrap code at
  `FD84-FF53` are excluded from compensation. Existing opcode-only encoding
  remains unchanged.

## Recorded build result

The source build and complete local packaging passed with the user's exact
saved tuning. Against the preserved, source-assembled failed candidate with
that same tuning, only 21 Konami padding bytes changed. All three main CPU
images are identical. Every Konami byte outside the reviewed compensation
ranges is identical, including helper instructions, bootstrap data/code,
diagnostics and vectors.

The comparison and exact final build/package binding are recorded in
[CHECKSUM_COMPENSATION_RESULTS.json](CHECKSUM_COMPENSATION_RESULTS.json).
The build also writes its normal structural and verification reports under
`src/gyruss-nova/build/`.

Tests and emulator checks were skipped at the user's request. The existing
hardware timing and deployment block remains in force; this repair establishes
checksum representability and source-build structure, not gameplay validation.
