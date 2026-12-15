; Owned $56FB-$570D; source-defined warning implementation.
ENTRY_PROJECT_ROW:
    LD A,($9B09)
    ADD A,7
    ; Keep top cues below the HUD: row3 rather than row2. Both prediction
    ; radii (24/111px) give y13..235, so ADD7 cannot overflow here.
    ; The 7px emanation still intersects both native sprite centerings.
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
