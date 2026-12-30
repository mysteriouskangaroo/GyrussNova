SCORE_LEADER_INSERT: ; Native15A0 public entry, carry means no qualification.
    CALL SCORE_PLAYER_START
    LD A,4
    ADD A,E
    LD E,A
    LD HL,$9B44
    LD B,5
SCORE_LEADER_FIND:
    PUSH HL
    PUSH DE
    CALL SCORE_COMPARE
    JR NC,SCORE_LEADER_QUALIFIED
    POP DE
    POP HL
    LD A,8
    RST $08
    DJNZ SCORE_LEADER_FIND
    SCF
    RET
SCORE_LEADER_QUALIFIED:
    DEC B
    JR Z,SCORE_LEADER_LAST
    LD HL,$9B5F
    LD DE,$9B67
    LD A,B
    ADD A,A
    ADD A,A
    ADD A,A
    LD C,A
    LD B,0
    LDDR
    EX DE,HL
    JR SCORE_LEADER_FILL
SCORE_LEADER_LAST:
    LD HL,$9B67
SCORE_LEADER_FILL:
    LD (HL),$83
    DEC HL
    LD (HL),$83
    DEC HL
    LD (HL),$83
    LD ($9411),HL
    DEC HL
    POP DE
    LD BC,5
    EX DE,HL
    LDDR
    LD A,E ; Entry start minus1, map0/8/16/24/32 to text row offsets0/2/4/6/8.
    SUB $3F
    RRCA
    RRCA
    CALL $3C91 ; Shift stage tags in the same order as the five records.
    RST $08
    LD ($9413),HL
    POP HL
    RET ; RST $08 added at most eight to $11, clearing carry.
SCORE_COMPARE: ; DE player MSB, HL candidate MSB; preserve B, carry if lower.
    LD C,5
SCORE_COMPARE_LOOP:
    LD A,(DE)
    CP (HL)
    RET NZ
    DEC DE
    DEC HL
    DEC C
    JR NZ,SCORE_COMPARE_LOOP
    SCF ; Older ties precede this run. Tying fifth does not qualify.
    RET
    ASSERT $ <= $1601
    DEFS $1601-$,0
    DB $08 ; Native4BC0 borrowed constant, relocated from live opcode15B4.
    ASSERT $ == $1602
; Ten distinct regular routes; rotations/reflections supply their entrance variants.
ENTRY_RANDOM_REGULAR_IDS:
    DB 0,0,4,4,8,9,12,13,16,18,20,21
ENTRY_RANDOM_COUNT:
    LD A,($91AE)
    AND 1 ; 00 regular or 33 chance.
    ADD A,9
    RET
    DEFS $1616-$,0
SCORE_LEADER_SUM_COMPENSATION:
    DB $BB ; Generated1550..164F sum; unreachable after compare RET.
