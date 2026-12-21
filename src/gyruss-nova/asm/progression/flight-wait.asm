; IX+8 counts launch ticks. Preserve an initial zero's byte wrap.
    ASSERT $ == $27E0
    LD A,(IX+8)
    LD B,A
    LD HL,SPEED_ENTRY_TICKS
    SUB (HL)
    LD (IX+8),A
    JP Z,$26C8
    RET NC
    LD A,B
    AND A
    RET Z
    ; Wait was one with two ticks due. Release and fly the remaining tick.
    INC (IX+8)
    CALL $26C8
    JP $26CF
    DEFS $27FF-$,0
