; Native1476 public row entry: HL points at score start, DE at rank tile.
SCORE_LEADER_ROW:
    PUSH HL
    LD A,L
    SUB $40
    RRCA
    RRCA
    RRCA
    INC A
    CALL $078E ; Existing numeric glyph/color writer.
    LD HL,$FFA0 ; Two blank cells between the rank and the widest score.
    ADD HL,DE
    EX DE,HL
    POP HL
    PUSH HL
    INC HL
    INC HL
    INC HL
    INC HL
    CALL SCORE_DRAW
    LD D,$85 ; x13 to x21. Keep the initials aligned with the entry cursor.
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
    ; The ending also adds to a private BCD subtotal at 9300. Only
    ; live player scores (9B30/35) update the high score and HUD.
    BIT 3,D
    RET Z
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
    LD (HL),L ; 9B00 starts the zero fill.
    LDIR
    LD H,B
    LD L,B ; LDIR left BC=0. Native5F7F stores HL to both stage counters.
    LD ($9E9C),HL ; Death/new game starts a fresh draw, even mid-stage.
    RET
    ASSERT $ <= $14DB ; Also retire rank-suffix table14CC..14DA (sole reader replaced).
    ASSERT $ == $14D6
ENTRY_NATIVE_VECTOR_INDEX:
    AND $FC
    RET Z
    DEC A
    RET
    ASSERT $ == $14DB
