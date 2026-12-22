; State 12 moves before turning. Scale the eight-unit turn by the
; same distance and keep the zero-timer radial exit at 2644.
    CALL $A6A3
    LD (IX+5),A
    JR C,$2644
    LD A,B
    ADD A,A
    ADD A,A
    ADD A,A
    BIT 0,(IX+7)
    JR NZ,SWEEP_ADD
    NEG
SWEEP_ADD:
    ADD A,(IX+1)
    LD (IX+1),A
    RET
    DEFS $2644-$,0
