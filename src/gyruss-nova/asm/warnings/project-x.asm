; The row uses the native sprite centering bias for each gate.
ENTRY_PROJECT_X:
    BIT 6,E ; Radius 108 for outer, 15, 16 or 24 for inner.
    POP DE ; D = signed Y.
    JR NZ,ENTRY_ORBIT_COLUMN
    DEC D
    DEC D
    DEC D
ENTRY_ORBIT_COLUMN:
    ADD A,103 ; Projected horizontal center minus 8.
    JP ENTRY_OUTER_COLUMN

; Bit 6 is private to the pending address. Remove it before either
; background read. Save both cells left to right, even at the edges.
ENTRY_SAVE_LEFT:
    BIT 6,H
    RES 6,H
    JR Z,ENTRY_SAVE_FIRST
    LD A,(IX+9)
    LD (IX+9),C ; Arrow on left, formation symbol on right.
ENTRY_SAVE_FIRST:
    JP $53D9
    ASSERT $ <= $52C3
    DEFS $52C3-$,$00
