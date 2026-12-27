; All eight native quarter vectors expand once at boot, at100% magnitude.
    ASSERT $ == $4F70
VECTOR_INIT:
    LD IX,$4FD2
    LD HL,$9C00
; PROG_INIT supplies B=8; reclaim the old continuation for runtime drawing.
VECTOR_OUTER:
    PUSH BC
VECTOR_READY:
    CALL PROG_VECTOR_LOOKUP
    POP BC
    DJNZ VECTOR_OUTER
    RET
    ASSERT $ <= SPEED_FRAME
    DEFS SPEED_FRAME-$,0
    ASSERT $ == SPEED_FRAME
    LD A,($9400)
    LD (SPEED_REAL),A
    LD A,($91AE)
    AND A
    LD A,($9B2D)
    LD D,A
    JR NZ,FRAME_BONUS
    AND 3
FRAME_BONUS:
    RLCA
    RLCA
    AND 15
    LD HL,SPEED_ENTRY_RATE_PREP
    RST $08
    LD HL,SPEED_ENTRY_FRACTION
    CALL SPEED_CLOCK
    LD A,D
    AND 12
    ADD A,16
    JP SPEED_CLOCK
    ASSERT $ <= $4FA8
    DEFS $4FA8-$,0
ENTRY_RELEASE_BATCH:
    CALL $02D2 ; ENTRY_RESOLVE_BATCH
    DEC HL
    JP TUNE_RELEASE_BATCH
    DEFS $4FAF-$,0
    ASSERT $ == $4FAF
