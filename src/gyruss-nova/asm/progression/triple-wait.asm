; Subtract once, preserving the initial zero's byte wrap. A release
; can leave either one or two native steps to fly in this frame.
    ASSERT $ == $27E0
    LD A,(IX+8)
    LD B,A
    LD HL,SPEED_ENTRY_TICKS
    SUB (HL)
    LD (IX+8),A
    JP Z,$26C8
    RET NC
    NEG
    LD C,A
    LD A,B
    AND A
    RET Z
    XOR A
    LD (IX+8),A
    LD B,C
    JP $A64B
    DEFS $27FF-$,0
