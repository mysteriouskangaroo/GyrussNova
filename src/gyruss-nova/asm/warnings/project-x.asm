; Owned $52A7-$52C2; source-defined warning implementation.
ENTRY_PROJECT_X:
    LD A,(IY+3)
    ADD A,64
    CALL ENTRY_COMPONENT
    RET C
    ADD A,$78
    CP 2
    RET C
    CP 241
    CCF
    RET C
    SUB 18
    JP NC,ENTRY_PROJECT_RIGHT
    XOR A
    JP ENTRY_PROJECT_RIGHT

    ASSERT $ <= $52C3
    DEFS $52C3-$,$00
