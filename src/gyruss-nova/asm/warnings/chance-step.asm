; Both real and virtual entries use the same loop vector selector.
ENTRY_FORECAST_MOTION:
    LD A,($91AE)
    AND A
    JP Z,$4F16
    CALL $0BDC
    LD HL,$9B0A
    INC (HL)
    LD A,(HL)
    CALL PROG_BONUS_EXTRA ; Same four-phase clock as live movement.
    RET
    DEFS $335A-$,0
    ASSERT $ == $335A
NOVA_LOOP_FIRE_QUARTER:
    JP PROG_FIRE_GATE
    DEFS $3362-$,0
    ASSERT $ == $3362
