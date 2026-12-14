; Owned $4ABB-$4AD9; source-defined warning implementation.
ENTRY_DRAW_ALL:
    LD IX,$9B10
    LD A,($9B03)
    LD B,A
ENTRY_DRAW_CELL:
    LD L,(IX+0)
    LD H,(IX+1)
    LD A,(IX+4)
    LD (HL),A
    RES 2,H
    LD (HL),$21
    LD DE,5
    ADD IX,DE
    DJNZ ENTRY_DRAW_CELL
    RET

    ASSERT $ <= $4ADA
    DEFS $4ADA-$,$00
