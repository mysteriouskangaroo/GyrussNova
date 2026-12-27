; Keep the 36 identities in order. Only occupied records need IX/IY.
    ASSERT $ == $23B0
    LD A,($9400)
    RRCA
    AND $1F
    ADD A,$1B
    LD L,A
    LD H,$24 ;241B+index never crosses the page.
    LD A,($9475)
    ADD A,(HL)
    LD ($9475),A
    LD B,A ; Share both oscillator offsets across the 36 positions.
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
    LD C,A
    ; Chance has no parked identities. Advance both clocks above, keep
    ; the moving population in 922E and omit the 36 empty records.
    LD A,($91AE)
    AND A
    RET NZ
    ; All views fit in 9860..98EF. The alternate bank walks
    ; records in HL. Derive a view only for an occupied identity.
    LD IYH,$98
    EXX
    LD B,36
    CALL PARKED_STRIDES
PARKED_NEXT:
    LD A,(HL)
    AND A
    JP Z,PARKED_EMPTY
    PUSH HL
    POP IX
    ; B runs 36..1. Low byte = 4*(60-B) = $60..$EC.
    LD A,C
    SUB B
    ADD A,A
    ADD A,A
    LD IYL,A
    LD A,(HL)
    EXX
    LD HL,$922E
    INC (HL)
    INC A
    JR NZ,PARKED_EFFECT
    CALL $30DB
    LD A,B
    ADD A,(IX+12)
    LD (IY+3),A
    LD A,C
    ADD A,(IX+13)
    LD (IY+0),A
    JR PARKED_ADVANCE
    DEFS $2411-$,0
    ASSERT $ == $2411
    POP BC ; Native2464's manual effect return; no save on other paths.
PARKED_ADVANCE:
    EXX
PARKED_EMPTY:
    ADD HL,DE
    DJNZ PARKED_NEXT
    RET
PARKED_EFFECT:
    PUSH BC
    JP $2464
    ASSERT $ == $241B
