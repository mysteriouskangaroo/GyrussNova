; Owned $56FD-$570D; source-defined warning implementation.
ENTRY_PROJECT_ROW:
    LD A,($9B09)
    ADD A,7
    JR NC,ENTRY_ROW_CLAMP
    LD A,248
ENTRY_ROW_CLAMP:
    RRCA
    RRCA
    RRCA
    AND 31
    RST $18
    AND A
    RET

    ASSERT $ <= $570E
    DEFS $570E-$,$00
