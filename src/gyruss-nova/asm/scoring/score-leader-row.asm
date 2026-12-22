; Native1476 public row entry: HL points at score start, DE at rank tile.
SCORE_LEADER_ROW:
    PUSH HL
    LD A,L
    SUB $40
    RRCA
    RRCA
    RRCA
    AND 7
    INC A
    CALL $078E ; Existing numeric glyph/color writer.
    LD HL,$FF80 ; Start score four cells after rank, as stock.
    ADD HL,DE
    EX DE,HL
    POP HL
    PUSH HL
    INC HL
    INC HL
    INC HL
    INC HL
    CALL SCORE_DRAW
    RST $20 ; Keep the native initials/cursor x160 after the wider score.
    RST $20
    RST $20
    POP HL
    LD A,5
    RST $08 ; Returns first initial and leaves HL there.
    LD B,3
SCORE_LEADER_INITIAL:
    LD A,(HL)
    CALL $0796
    INC HL
    RST $20
    DJNZ SCORE_LEADER_INITIAL
    RET
SCORE_COMMIT:
    INC DE
    PUSH DE
    LD HL,$940F
    CALL SCORE_COMPARE
    POP DE
    JR C,SCORE_DRAW_CURRENT
    LD HL,$940F
    EX DE,HL
    LD BC,5
    LDDR
    CALL SCORE_DRAW_HIGH
SCORE_DRAW_CURRENT:
    LD A,($9662)
    AND A
    JP Z,SCORE_DRAW_P1
    JP SCORE_DRAW_P2
SCORE_NEW_GAME:
    ASSERT $ == $14C4 ; Cross-chip call at5F73.
    ; Only on a fresh game. Drop the queued batch, its saved route,
    ; preview cells and catalog ID before clearing both player scores.
    ; Stop at 9B39, below the leaderboard. Death and resume bypass this.
    LD BC,$39
RESET_ENTRY_STATE:
    ASSERT $ == $14C7
    ; A turn boundary enters here with BC=47 to retain both scores.
    LD HL,$9B00
    LD DE,$9B01
    LD (HL),0
    LDIR
    LD HL,0 ; Native5F7F stores this to both saved stage counters.
    RET
    ASSERT $ <= $14DB ; Also retire rank-suffix table14CC..14DA (sole reader replaced).
    ASSERT $ == $14D5
ENTRY_NATIVE_VECTOR_INDEX:
    AND $FC
    RET Z
    DEC A
    RET
    DEFS $14DB-$,0
