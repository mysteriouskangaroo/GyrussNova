; Owned $565A-$5675; source-defined warning implementation.
ENTRY_WAIT_GATE:
    LD A,($9B0E)
    AND A
    RET NZ
    LD A,($9000)
    JP $26C1

    DEFS $5666-$,$00
ENTRY_COPY_PHASE:
    LD A,(HL)
    LD (IX+2),A
    INC HL
    LD A,(HL)
    LD (IX+3),A
    POP HL ; Paired with027B; tail-called by the phase selector.
    RET
    ASSERT $ <= $5676
    DEFS $5676-$,$00
