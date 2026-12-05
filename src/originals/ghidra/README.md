# Canonical Ghidra project

Local `Gyruss.gpr` contains source-built main Z80 and Konami-1 programs.
Reproduce with `tools/Initialize-Ghidra.ps1 -Tree originals` after building.
The database is ignored; annotation scripts and assembly are the durable
reference. The Konami-1 view contains selectively decoded opcode bytes and
raw operands/data; it is not a physical ROM image. See the root README and
GAME_RULE_TRACES.md for scope and unresolved analysis.
