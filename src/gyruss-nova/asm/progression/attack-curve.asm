; State 10 turns before moving. A double step uses the final heading
; for both increments. End the arc once even if the timer had one left.
    CALL $A6A3
    LD (IX+5),A
    JP Z,$2683
    LD A,B
    ADD A,A
    BIT 0,(IX+7)
    JR Z,CURVE_ADD
    NEG
CURVE_ADD:
    ADD A,(IX+1)
    LD (IX+1),A
