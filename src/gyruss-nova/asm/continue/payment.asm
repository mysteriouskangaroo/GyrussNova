OFFER_DECIDE:
    CALL $1720 ; selected upright/cocktail stick
    BIT 2,A
    JP NZ,OFFER_DECLINE
    LD A,($9440)
    AND A
    JP NZ,OFFER_ACCEPT
    LD HL,$9406
    LD A,(HL)
    AND A
    JP Z,OFFER_TICK
    SUB 1
    DAA
    LD (HL),A
    CALL $135A
    JP OFFER_ACCEPT
    ASSERT $ == $5643
NAME_GLYPH:
    LD DE,($9413)
    LD A,($9419)
    CP 26
    JR C,NAME_ALPHA
    LD A,$83
    RET Z
    LD A,$68 ; existing left arrow in bank 1
    RET
NAME_ALPHA:
    LD HL,$4DDC
    RST $08
    RET
