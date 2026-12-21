; Native parked enemies: same36 records, animation phases and coordinate writes.
; Keep IX/IY traversal, population accounting and native effect return2411.
; Only effects need the outer BC save.30DB now saves BC on its art-update path.
    ASSERT $ == $23B0
    LD IX,$90B0
    LD IY,$9860
    LD B,36 ; Same immutable09E7 count; build guard retains09E7=24hex.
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
    CALL PARKED_STRIDES
    ASSERT $ == $23E9
PARKED_NEXT:
    LD A,(IX+0)
    AND A
    JR Z,PARKED_ADVANCE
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
    ADD IX,DE
    ADD IY,BC
    EXX
    DJNZ PARKED_NEXT
    RET
    ASSERT $ == $241B
