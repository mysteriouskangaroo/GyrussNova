# Warning visibility and native GYRUSS title

The rightmost cue used to place its arrow in a hidden video column. The tile
RAM covers256px across, but the upright game displays224px: columns2..29.
The old208px projection clamp accounted for the marker but omitted its later
8px centering shift and second8px arrow.558A now clamps at200px, keeping the
whole badge visible. The extreme right-edge marker moves one tile inward;
its own7px glyph must still intersect the actual enemy crossing. Arrow bearing,
routes, speed, timing, native appearance sounds and all six chance sets retain
their rules. This changes two immediate operands and adds no frame work.

The missing logo had a separate cause. Native057F sums40A0..419F and requires
1B before fixed ADD E5 / JP NZ4876 allows drawing at058F. The parameter-loader
refactor changed this protected region's sum toA8. The art-preservation test
passed because all196 title glyphs and their graphics were still present;
the checksum prevented their display.

The build now preserves the native1B sum through unused profile-tail412D,
inside the already-owned15-byte former parameter record. The stage counter
can select only eleven profiles4122..412C, and both original parameter slots
alias the identical42CD record. No instruction executes or profile reads412D.
Two source-assembly passes balance it before the existing full-program
compensation. The title loop, its fixed expected E5 and failure branch remain
unchanged. The later requested combined [GYRUSS NOVA wordmark](GYRUSS_NOVA_LOGO.md)
also replaces the title map and135 reserved title glyphs in gyrussk.4.
PROM, sound, sprite and Konami-1 images remain unchanged.

Validation requires all196 title glyph/color cells on actual cold boot,
successful checksum/draw entries and no failure entry. The full video image
must match the source-built canonical screen outside the explicit logo and Cownami, and the
rendered screenshot is inspected. Structural checks and a damaged412D unit
fixture prevent recurrence. Warning tests require visible glyph/arrow cells
on all48 formation types, with a separate snapshot for every bonus batch.
The existing fractional overlap, actual crossing, direction, death/READY,
native integrity and NMI deadline checks remain required.

See [validation record](WARNING_VISIBILITY_AND_TITLE_VALIDATION.json).
Emulator observations do not establish exhaustive physical-board timing or
readiness to burn and install.
