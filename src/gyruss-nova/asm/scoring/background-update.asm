; Keep the 36 identities in order. Only occupied records need IX/IY.
    ASSERT $ == $23B0
    LD A,($9400)
    LD C,A ; Cache the frame for30DB; C is dead outside this native update.
    RRCA
    AND $1F
    ADD A,$1B
    LD L,A
    LD H,$24 ;241B+index never crosses the page.
    LD A,($9475)
    ADD A,(HL)
    LD ($9475),A
    LD A,($923E)
    INC A
    LD ($923E),A
    RRCA
    AND $1F
    ADD A,$3B
    LD L,A ; H remains24;243B+index never crosses the page.
    LD A,($9476)
    ADD A,(HL)
    LD ($9476),A
    ; Chance has no parked identities. Advance both clocks above, keep
    ; the moving population in 922E and omit the 36 empty records.
    LD A,($91AE)
    AND A
    RET NZ
    ; All views fit in 9860..98EF. The alternate bank walks
    ; records in HL and carries only the low byte of each view.
    LD IYH,$98
    EXX
    LD B,36
    CALL PARKED_STRIDES
    ASSERT $ == $23E5
PARKED_NEXT:
    LD A,(HL)
    AND A
    JR Z,PARKED_EMPTY
    PUSH HL
    POP IX
    LD IYL,C
    EXX
    LD HL,$922E
    INC (HL)
    INC A
    JR Z,PARKED_LIVE
    PUSH BC
    JP $2464
PARKED_LIVE:
    ASSERT $ == $23FA
    CALL $30DB
    LD A,($9475)
    ADD A,(IX+12)
    LD (IY+3),A
    LD A,($9476)
    ADD A,(IX+13)
    LD (IY+0),A
    JR PARKED_ADVANCE
    ASSERT $ == $2411
    POP BC ; Native2464's manual effect return; no save on other paths.
PARKED_ADVANCE:
    EXX
PARKED_EMPTY:
    ADD HL,DE
    LD A,C
    ADD A,4
    LD C,A
    DJNZ PARKED_NEXT
    RET
    ASSERT $ == $241B
