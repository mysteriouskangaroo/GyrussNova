; Owned $558A-$55A5; source-defined warning implementation.
ENTRY_PROJECT_RIGHT:
    CP 209
    JR C,ENTRY_PROJECT_COLUMN
    LD A,208
ENTRY_PROJECT_COLUMN:
    LD B,A
    LD A,239
    SUB B
    AND $F8
    LD L,A
    LD H,0
    ADD HL,HL
    ADD HL,HL
    LD DE,$8400
    ADD HL,DE
    JP ENTRY_PROJECT_ROW

    ASSERT $ <= $55A6
    DEFS $55A6-$,$00
