; Owned $558A-$55A5; source-defined warning implementation.
ENTRY_PROJECT_RIGHT:
    CP 201 ; Reserve the whole two-cell badge inside the224px visible field.
    JR C,ENTRY_PROJECT_COLUMN
    LD A,200 ; Emanation ends at215; its right-hand arrow ends at223.
ENTRY_PROJECT_COLUMN:
    LD B,A
    LD A,239
    SUB B
    AND $F8
    LD L,A
    LD H,$21
    ADD HL,HL
    ADD HL,HL
    JP ENTRY_PROJECT_ROW

    ASSERT $ == $559E
ENTRY_CLOCK_TICK:
    CALL CAP_WARNING_RAPID
    RET NC
    JP $03B8 ; Draw the queued cue while the preceding formation is still active.
    ASSERT $ <= $55A6
    DEFS $55A6-$,$00
