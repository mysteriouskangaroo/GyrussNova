; Retired pointer rows20/21; selected entry consumers never use these bytes.
    ASSERT $ == $51F2
VECTOR_ADVANCE_OUTER:
    POP BC
    DJNZ VECTOR_REPEAT
    RET
VECTOR_REPEAT:
    JP VECTOR_OUTER
    ASSERT $ == PROG_STORE_WORD
    LD (HL),E
    INC L
    LD (HL),D
    RET
    DEFS $5202-$,0
    ASSERT $ == $5202
