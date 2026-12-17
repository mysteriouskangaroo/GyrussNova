; Quarter vectors are expanded only at boot/stage preparation.
    ASSERT $ == $4F70
VECTOR_INIT:
    LD IX,$4FD2
    LD HL,$9C00
    LD B,8
VECTOR_OUTER:
    PUSH BC
    LD A,IXL
    CP $E2
    JR Z,VECTOR_FIXED
    CP $42
    JR Z,VECTOR_ENEMY
    LD A,($9B2D)
    AND 3
    JR VECTOR_READY
VECTOR_FIXED:
    XOR A
    JR VECTOR_READY
VECTOR_ENEMY:
    PUSH HL
    LD A,($960A)
    LD HL,$44A2
    RST $10
    PUSH DE
    POP IX
    POP HL
    LD A,($9B2D)
    RRCA
    RRCA
    AND 3
VECTOR_READY:
    LD B,A
    CALL PROG_VECTOR_LOOKUP
    JP VECTOR_ADVANCE_OUTER
    DEFS $4FAF-$,0
    ASSERT $ == $4FAF
