; Lossless quarter-wave expansion before NMI enable; no hot-path work.
    ASSERT $ == $4F70
VECTOR_INIT:
    LD IX,$4FD2
    LD IY,$9C00
    LD B,8
VECTOR_OUTER:
    PUSH BC
    LD BC,$2000
VECTOR_INNER:
    LD A,C
    AND 15
    CP 9
    JR C,VECTOR_INDEX
    NEG
    ADD A,16
VECTOR_INDEX:
    LD DE,0
    CP 8
    JR Z,VECTOR_ZERO
    ADD A,A
    LD E,A
    PUSH IX
    POP HL
    ADD HL,DE
    LD E,(HL)
    INC HL
    LD D,(HL)
VECTOR_ZERO:
    LD A,C
    ADD A,8
    AND 16
    JR Z,VECTOR_POSITIVE
    XOR A
    SUB E
    LD E,A
    SBC A,A
    SUB D
    LD D,A
VECTOR_POSITIVE:
    LD (IY+0),E
    LD (IY+1),D
    JP VECTOR_ADVANCE_INNER
    DEFS $4FAF-$,0
    ASSERT $ == $4FAF
