; Queued once before the first forecast. E = catalog ID, A = packed layout.
; C is the random byte rotated right once, keeping its direction in bit7.
ENTRY_WAVE_DIRECTION:
    LD B,A
    LD A,E
    CP 40
    JR NC,ENTRY_BONUS_START
    ; Ordered selection keeps D=0..23. A random draw returns DE pointing
    ; into the source table on page 51 or 52. Only an ordered two-warps
    ; entry uses the fixed sweep. All draws retain the sample in C.
    LD A,D
    AND $43 ; Bit 6 marks a random draw, bits 0..1 give the ordered phase.
    DEC A
    LD A,C
    RET NZ
    LD A,B
    RLCA
    RLCA
    RLCA
    RET
ENTRY_BONUS_START:
    ; Three overlapping four-byte rows at 039D. Bit6 of C supplies the
    ; opposite half-turn. The lookup edits only bits3..5 of the sample.
    LD A,C
    AND 3
    ADD A,B
    AND 15 ; Ignore the 180-degree storage alias.
    LD HL,$039D-2
    RST $08
    XOR C
    AND $38
    XOR C
    LD C,A
    JP $046B
    ASSERT $ <= $4251
    DEFS $4251-$,$00
