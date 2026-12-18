SCORE_DRAW_LOW:
    CALL SCORE_PAIR
    DEC HL
    CALL SCORE_PAIR
    DEC HL
    JP $077F ; Last pair always numeric, preserving stock zero display.
SCORE_PAIR:
    LD A,(HL)
    RRCA
    RRCA
    RRCA
    RRCA
    AND $0F
    CALL SCORE_DIGIT_A
    RST $20
    LD A,(HL)
    AND $0F
    CALL SCORE_DIGIT_A
    RST $20
    RET
SCORE_DIGIT:
    LD A,(HL)
SCORE_DIGIT_A:
    AND A
    JR NZ,SCORE_DIGIT_FOUND
    INC B
    DEC B
    JR NZ,SCORE_DIGIT_FOUND
    LD A,$83
    JP $0796 ; Raw glyph/color store, no lookup.
SCORE_DIGIT_FOUND:
    LD B,1
    PUSH HL
    LD HL,$3362
    CP 10
    JR C,SCORE_DIGIT_LOOKUP
    SUB 10
    LD HL,$4DDC ; Existing native A-Z glyph aliases, no graphics change.
SCORE_DIGIT_LOOKUP:
    RST $08
    POP HL
    JP $0796
    ASSERT $ == $07DD
BONUS_STAR_CLEAR_LOOP:
    LD (HL),A ; Chance stages have no parked enemies; hide their decorative views.
    ADD HL,DE
    DJNZ BONUS_STAR_CLEAR_LOOP
    JP $9EB7 ; Adaptive live-star path; chance never uses ship-death particles.
    ASSERT $ <= $07E4
    DEFS $07E4-$,0
