; Lossless quarter-wave expansion before NMI enable; no hot-path work.
    ASSERT $ == $4F70
VECTOR_INIT:
    LD IX,$4FD2
    LD HL,$9C00 ; Destination; preserve across the native indexed word read.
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
    PUSH HL
    PUSH IX
    POP HL
    RST $10 ; Native word lookup, A=index0..7; preserves BC, returns DE.
    POP HL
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
    LD (HL),E
    INC HL
    LD (HL),D
    INC HL
    INC C
    DJNZ VECTOR_INNER
    JP VECTOR_ADVANCE_OUTER
    DEFS $4FAF-$,0
    ASSERT $ == $4FAF
