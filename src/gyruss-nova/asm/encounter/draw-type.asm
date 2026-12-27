; A is the number of distinct shapes. Save the rank drawn from the
; remaining shapes, not the expanded ID. Undo earlier removals newest
; first, skipping one hole per previous draw. At most three comparisons.
    ASSERT $ == $3739
DRAW_TYPE:
    LD HL,$9E9C ; Retired mover views. Full cleanup resets the count.
    SUB (HL)
    LD E,A
    LD B,(HL)
    INC (HL)
    LD A,(HL)
    RES 2,(HL) ; Fourth and last group. Never address beyond the four ranks.
    RST $08 ; Address this draw's rank at 9E9D..9EA0.
    PUSH HL
    CALL $1381
    CALL $2C82 ; HL = sample * remaining
    LD A,L
    RLCA
    RLCA
    AND 2
    LD C,A ; Bit 1 selects one of two bonus source variants.
    LD A,H
    POP HL
    LD (HL),A
    INC B
    JR DRAW_TEST
DRAW_EXPAND:
    DEC L
    CP (HL)
    JR C,DRAW_TEST
    INC A
DRAW_TEST:
    DJNZ DRAW_EXPAND
    RET
    ASSERT $ <= $3760
    DEFS $3760-$,0
