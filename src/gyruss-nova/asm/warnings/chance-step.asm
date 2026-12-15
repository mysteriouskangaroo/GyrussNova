; Both real and virtual entries use the same loop vector selector.
ENTRY_FORECAST_MOTION:
    LD A,($91AE)
    AND A
    JP Z,$4F16
    CALL $0BD7
    LD HL,$9B0A
    INC (HL)
    BIT 0,(HL)
    CALL Z,$0BC4 ; Same alternating virtual phase, incremented before testing.
    RET
    ASSERT $ == $335A
NOVA_LOOP_FIRE_QUARTER:
    LD A,($9B2D)
    CPL
    AND B
    AND $30
    RET
    ASSERT $ == $3362
