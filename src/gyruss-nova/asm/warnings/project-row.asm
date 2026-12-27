; Owned $56FB-$570D; source-defined warning implementation.
ENTRY_PROJECT_ROW:
    ADD HL,HL
    ADD HL,HL
    LD A,D
    ADD A,124+7 ; top + 7 at the orbit, top + 4 on center exits
    ; Keep the top three HUD rows clear.
    CP 24
    JR NC,ENTRY_ROW_CLAMP
    LD A,24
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
