; Owned $5250-$526E; source-defined warning implementation.
ENTRY_PROJECT:
    LD HL,($9B04) ; L = profile, H = layout. Test the chosen route on any loop.
    RR H
    JP NC,ENTRY_OUTER_GATE
    LD A,L
    AND 6 ; Paired center layouts use icon slot 0. Singles use 2 or 4.
    JP ENTRY_CENTRAL_GATE
    DEFS $525F-$,$00
    ASSERT $ == $525F
ENTRY_PROJECT_RADIUS:
    LD B,L ; Retain the selected profile across both component products.
    LD A,(IY+3)
    CALL ENTRY_COMPONENT
    PUSH AF ; signed Y, recovered in D after the second projection
    LD A,C ; ENTRY_COMPONENT keeps the original angle in C.
    ADD A,64
    CALL ENTRY_COMPONENT
    JR ENTRY_PROJECT_X

    ASSERT $ <= $526F
    DEFS $526F-$,$00
