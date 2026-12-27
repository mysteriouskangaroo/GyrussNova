; State 8 belongs to the player whose save was just written by $093F.
; Only the matching Start edge can turn into a purchase or cancellation.
OFFER_UPDATE:
    LD HL,($97C9)
    LD A,H
    CP $10
    JR NZ,OFFER_READY
    LD A,L
    CP 60
    CALL NC,OFFER_STATIC
OFFER_READY:
    CALL OFFER_DRAW
    CALL $20D2
    LD B,A
    LD A,($9662)
    AND A
    LD A,B
    JR Z,OFFER_P1
    RRCA
OFFER_P1:
    BIT 3,A
    JP NZ,OFFER_DECIDE
OFFER_TICK:
    LD HL,$97C9
    DEC (HL)
    RET NZ
    LD (HL),60
    INC L
    LD A,(HL)
    SUB 1
    DAA
    LD (HL),A
    RET NZ
OFFER_DECLINE:
    JP $427A
    DEFS $55DC-$,0
    ASSERT $ == $55DC
    BIT 6,L ; $9624 or $9644
    JP Z,$0755
    JP $075F
