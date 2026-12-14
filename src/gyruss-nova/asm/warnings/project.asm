; Owned $5250-$526E; source-defined warning implementation.
ENTRY_PROJECT:
    LD A,($9B05)
    RRA
    JP C,ENTRY_CENTRAL_GATE
    LD A,(IY+0)
    LD HL,$56D0
    RST $08
    LD E,A
ENTRY_PROJECT_RADIUS:
    LD A,(IY+3)
    CALL ENTRY_COMPONENT
    RET C
    ADD A,$7C
    LD ($9B09),A
    JP ENTRY_PROJECT_X

    ASSERT $ <= $526F
    DEFS $526F-$,$00
