# References

The pinned [MAME 0.256 Gyruss driver](https://github.com/mamedev/mame/blob/mame0256/src/mame/konami/gyruss.cpp)
is the initial reference for ROM regions, memory maps, CPU clocks, inputs,
sprite record format, raster behavior and graphics bit layout. The pinned
[Konami-1 implementation](https://github.com/mamedev/mame/blob/mame0256/src/mame/konami/konami1.cpp)
specifies the opcode-only address-dependent XOR masks; operands and data are
not decrypted.

Local copies are under `docs/references/mame/`, with exact source-file hashes
and URLs in `docs/references/manifest.json`. `tools/Update-References.ps1`
restores those pinned files and verifies the downloads. These are developer
source references, not game ROM downloads or original-ROM hash checks.

Actual board schematics, revision, socket markings and chip/programmer details
are not supplied/verified yet. MAME evidence supports initial reconstruction
and local testing, and does not replace physical-board timing or I/O review.
