; Return the rising edges in A. The currently held levels must be
; sampled at entry to each screen, even if no credit is available.
START_EDGES:
    LD HL,$97CB
    LD A,(HL)
    CPL
    LD B,A
    LD A,($942E)
    LD (HL),A
    AND B
    AND $18
    RET
    ASSERT $ == $20E0
OFFER_INIT:
    CALL START_EDGES
    LD HL,$97C9
    CALL RESET_OFFER
    DEC (HL)
    LD A,$B4
    LD ($9465),A
    RET
