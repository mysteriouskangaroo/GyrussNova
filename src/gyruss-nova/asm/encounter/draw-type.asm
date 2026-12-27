; Draw one of six planets and return 4 * planet + a variant (0..3).
; Store the rank among remaining planets. Undo earlier removals newest
; first, skipping one hole per previous draw. At most three comparisons.
    ASSERT $ == $3739
DRAW_PLANET:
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
    LD C,L ; Keep the fractional part separate from planet history.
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
    ; Append the top two fractional bits after expanding the planet.
    SLA C
    RLA
    SLA C
    RLA
    RET
    ASSERT $ <= $3760
    DEFS $3760-$,0
