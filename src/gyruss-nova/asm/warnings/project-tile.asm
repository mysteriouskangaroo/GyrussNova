; The arrow covers the corrected crossing. Put the shape on its
; trailing side on Low Curl and the nearest side otherwise. The projected left tile stays within x=0..208.
ENTRY_OUTER_COLUMN:
    CALL ENTRY_ROUND_PAIR
    CPL
    SUB 20 ; 239 - (corrected center - 4), in upright video column order.
    LD H,$21
    BIT 2,A
    JR Z,ENTRY_PROJECT_COLUMN
    SET 4,H ; Two doublings place the arrow-left flag in bit 6.
ENTRY_PROJECT_COLUMN:
    AND $F8
    LD L,A
    JP ENTRY_PROJECT_ROW
    DEFS $559E-$,0

    ASSERT $ == $559E
ENTRY_CLOCK_TICK:
    CALL CAP_WARNING_RAPID
    RET NC
    JP $03B8 ; Draw the queued cue while the preceding formation is still active.
    ASSERT $ <= $55A6
    DEFS $55A6-$,$00
