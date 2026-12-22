; State 9. Consume the heading timer in distance units. A segment
; boundary chooses a new heading on the following frame.
    LD A,(IX+7)
    AND A
    JR NZ,DEPART_MOVE
    LD HL,$47ED
    INC (IX+6)
    LD A,(IX+6)
    RST $08
    CP $FF
    JR NZ,DEPART_HEADING
    DEC (IX+5)
    JR Z,$47E3
    XOR A
    LD (IX+6),A
    LD A,$C0
DEPART_HEADING:
    LD (IX+1),A
    LD A,5
DEPART_MOVE:
    CALL $A6A6
    LD (IX+7),A
    DEFS $47C0-$,0
