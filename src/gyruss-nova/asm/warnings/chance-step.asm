; Owned $3346-$3361; source-defined warning implementation.
ENTRY_FORECAST_MOTION:
    LD A,($91AE)
    AND A
    JP Z,$4F16
    LD HL,$5092
    CALL $4EDB
    LD HL,$9B0A
    LD A,(HL)
    INC (HL)
    AND 1
    CALL NZ,$0BC8
    RET

    ASSERT $ <= $3362
    DEFS $3362-$,$00
