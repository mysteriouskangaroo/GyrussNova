; Owned $5250-$526E; source-defined warning implementation.
ENTRY_PROJECT:
    LD A,($9B05)
    RRA
    JP C,ENTRY_CENTRAL_GATE
    JP ENTRY_OUTER_GATE
ENTRY_INNER_CELL:
    ; Same centering helper, relocated inside owned projection padding.
    EX DE,HL
    RST $20
    EX DE,HL
    RET
    DEFS $525F-$,$00
ENTRY_PROJECT_RADIUS:
    LD A,(IY+3)
    CALL ENTRY_COMPONENT
    RET C
    ADD A,$7C
    LD ($9B09),A
    JP ENTRY_PROJECT_X

    ASSERT $ <= $526F
    DEFS $526F-$,$00
