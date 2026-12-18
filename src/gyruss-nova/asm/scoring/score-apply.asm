; Five-byte scores: three native little-endian BCD bytes, millions0..9,
; tens-of-millions0..35.9B30/35 are P1/P2;940B..0F is high;9B40..67 are five
; eight-byte leaderboard entries (five-byte score then three initials).
SCORE_APPLY:
    LD C,A
    LD B,0
    LD A,($9669)
    AND A
    JP Z,$06DD
    LD A,C
    AND A
    JP Z,$06F7
    LD HL,$413D
    ADD HL,BC
    ADD HL,BC
    ADD HL,BC
    CALL SCORE_PLAYER_START
    AND A
    LD B,3
SCORE_ADD_BCD:
    LD A,(DE)
    ADC A,(HL)
    DAA
    LD (DE),A
    INC DE
    INC HL
    DJNZ SCORE_ADD_BCD
    LD A,(DE)
    ADC A,0
    CP 10
    JR C,SCORE_STORE_MILLION
    XOR A
    LD (DE),A
    INC DE
    LD A,(DE)
    INC A
    CP 36
    JR C,SCORE_STORE_TOP
    XOR A ; Z9999999 wraps to zero, per user request.
SCORE_STORE_TOP:
    LD (DE),A
    DEC DE
    XOR A
SCORE_STORE_MILLION:
    LD (DE),A
    JP SCORE_COMMIT
SCORE_PLAYER_START:
    LD DE,$9B30
    LD A,($9662)
    AND A
    RET Z
    LD E,$35
    RET
    ASSERT $ <= $06D4
    ASSERT $ <= PROG_BOOT
    DEFS PROG_BOOT-$,0
    XOR A
    LD ($960A),A ; Safe native enemy quarter until the first stage is selected.
    JP $05D7
    DEFS $06D4-$,0
    DB $05 ; Native0719 borrows this byte as text command5.
    DEFS $06D7-$,0
    DB $07 ; Native2EF9 borrows the gameplay state7.
    DB $00
    DB $03 ; Native0FAB borrows the gameplay mode3.
    DEFS $06DC-$,0
SCORE_INTEGRITY_COMPENSATION:
    DB $4D ; Generated XOR compensation for0500..06FF.
    RET ; Native06DD remains the inactive-game return.
