; Owned $549E-$54B9; source-defined warning implementation.
; Wait/parity setup and retained actor fractions, both foreground-only.
ENTRY_FORECAST_PHASE:
    INC HL
    CALL $0BEA
    INC A
    LD ($9B0A),A
    LD A,64
    LD ($9B0F),A
    RET
    ASSERT $ == $54AC
ENTRY_SELECT_PHASE_SOURCE:
    LD A,($9B0E)
    RRCA
    LD HL,$9012
    JP C,$5666
    JP ENTRY_SECOND_PHASE_SOURCE
    ASSERT $ <= $54BA
    DEFS $54BA-$,$00
