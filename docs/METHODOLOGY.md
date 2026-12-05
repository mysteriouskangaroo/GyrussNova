# Development methodology and provenance

Created from the active MsPacIsBack project in `C:/code/MsPacIsBack` on
December 4, 2026 (America/New_York). No source-project files or Git history
were changed or copied into a new Git history. Ms. Pac-Man rules, RAM maps,
bank traps, checksum compensation, artwork and game-specific tests were not
carried into Gyruss.

The transferred process is: immutable local inputs; canonical Ghidra analysis;
commented physical assembly; source-only structural validation/CI; preserved
complete local archives; tests against the exact generated package; recoverable
deployment; and a named variation forked from a recorded validated baseline.
MsPacIsBack's `Project.ps1`, `Get-Sjasmplus.ps1`, `Update-References.ps1` and
`.gitattributes` were copied. The build backend, tree wrappers, Ghidra seeds,
smoke scenario, failure tests, launcher, release flow and CI were adapted for
Gyruss. Tool distributions are local/ignored, as in the source project.

Ghidra 12.2 and SjASMPlus 1.24.1 were copied from MsPacIsBack. No separate
decompiler or assembler was substituted. The main Z80 and physical DB-based
Konami-1 reconstruction build with SjASMPlus. A real 6809 mnemonic assembler
and a validated opcode-only encoder are needed before instruction edits to
that chip; the current physical source build does not pretend otherwise.
Sound processors are outside reconstruction scope at the user's request.

The supplied `gyruss.7z` has a 38-byte non-member trailing block. 7-Zip can
extract it but cannot update it in place. Packaging recompresses all extracted
members and explicit folders, overlays source-built chips, and verifies every
path, folder, size and unchanged member byte. Archive container bytes and
compression metadata need not match the input. The immutable template remains
unchanged.

No game ROMs were downloaded. Official MAME 0.256 source references identify
the hardware/regions and Konami opcode XOR rules; reference download integrity
checks are distinct from validation of source-built gameplay ROMs. Normal
builds do not compare assembled gameplay code with original CPU ROMs or
catalog ROM hashes. Checksums retained by the game itself are enforced from
the traced algorithm, not by borrowing Ms. Pac-Man's or Eight Ball Champ's.
