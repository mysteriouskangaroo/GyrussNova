# GYRUSS NOVA combined title

GYRUSS retains the original metallic lettering, resized above an italic NOVA
subtitle with short connecting wings. It is one224x56 title mark inside the
original28-column/seven-row area. Its frame position, color25, draw/clear loops
and196-cell count remain native. There is no additional foreground or NMI work.

`src/gyruss-nova/asm/title-logo.json` is the editable two-bit pixel source.
`tools/title_logo.py` deduplicates its8x8 tiles and generates the196-byte map
at3398..345B plus135 bank1 glyphs in gyrussk.4. It uses the established title
allocation, separate from all56 warning codes; no chip or bank is added.
The build invokes this compiler automatically, before source assembly and
native-integrity compensation. Never patch the output ROM or use a supplied
CPU/graphics ROM as an authoring input.

The original title allocation has145 codes. Reserve2F's all-zero tile and
83's original artwork, leaving143 assignable cells. The design needs135.
Code83 is blank in native erase color20, but its bank1 pixels are a real piece
of the old logo; it must not be treated as an all-zero glyph. The compiler
restores every unassigned title code from canonical graphics assembly before
applying the new source glyphs. Other character bytes, sprites, PROMs, sound
and Konami-1 remain unchanged.

Build checks require exact source/map/glyph agreement and the native title
checksum40A0..419F=1B with fixed ADD E5/JP NZ4876. Unit tests independently
decode every generated tile and check all12,544 source pixels in native
ROT90 orientation. Actual cold-boot tests require all196 glyph/color cells,
successful checksum and drawing entries, zero failure entries, and unchanged
screen data outside the title and Cownami. Inspect the rendered screenshot.
The warning and gameplay regressions still apply because code/data checks
and chip storage are shared. Emulator tests do not establish physical-board
timing or readiness to burn/install.

`tools/test_title_gameplay_art.py --baseline <preserved-pre-logo-candidate>`
also compares both matched24-stage tours with the source-built title-restoration
candidate. Require identical observations and all96 gameplay PNGs, covering
every combat/chance batch across all six planets. This supplies additional
evidence that the changed title glyphs do not leak into those gameplay scenes.

The indicator, title-check and combined-logo delivery are recorded together in
[WARNING_VISIBILITY_AND_TITLE_VALIDATION.json](WARNING_VISIBILITY_AND_TITLE_VALIDATION.json).
