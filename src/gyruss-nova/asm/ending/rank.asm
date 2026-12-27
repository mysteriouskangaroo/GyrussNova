ART_ONE_GLYPH:
    ADD A,$60
    LD (IY+1),A
    LD (IY+5),A
    LD A,B
    AND $C0
    OR 4
    JP NOVA_COLOR
    ASSERT $ == $3D29
RANK_FOOTER:
    ; Read the original copyright record, moving only the initials screen.
    ; The attract sequence checks individual letters at their native positions.
    CALL $134E
    INC E
    INC E
    JP $07EF
    ASSERT $ == $3D31
    DB $74,$74,$44,$73,$73,$44,$73,$73,$44,$73,$73,$44
    DB $72,$72,$44,$73,$73,$C4,$73,$73,$C4,$73,$73,$C4
    ASSERT $ == $3D49
; HL already points to the next score. DE is just past the initials, x24.
RANK_STAGE:
    PUSH HL
    LD A,L
    RRCA
    RRCA
    RRCA
    ADD A,$31 ; 48/8 + 31 = 3A for the first tag
    LD L,A
    LD D,$85
    ; x24 to x16, two spaces before the initials.
    LD A,(HL)
    AND A
    JR Z,RANK_DONE
    LD B,A
    CP 97
    LD HL,RANK_ALL
    JR Z,RANK_WON
    RST $20
    ; RANK_INSERT already stores the one-based stage reached. Convert
    ; all B units to packed decimal. Only the completion tag 97 draws ALL.
    XOR A
RANK_DECIMAL:
    INC A
    DAA
    DJNZ RANK_DECIMAL
    CALL $16FF
    JR RANK_DONE
RANK_WON:
    CALL $07EF
RANK_DONE:
    POP HL
    RET
    DEFS $3D73-$,0
    ASSERT $ == $3D73
LIFE_COUNT_ONLY:
    LD BC,$0711 ; Normal life redraws leave TRIPS and CREDIT in place.
    JP $42DF
    ASSERT $ <= $3D79
    DEFS $3D79-$,0
