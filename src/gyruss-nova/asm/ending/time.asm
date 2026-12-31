; Copied as Z80 data, only while no actor can run. The caller in
; fixed ROM requests page 3 again after this routine has returned.
    ASSERT $ == $ED20
    DISP $A600
PLAYED EQU $97D0 ; retired launch descriptor, HH MM SS hundredths
ELAPSED EQU PLAYED+3 ; little-endian BCD count of hundredths
TOTAL EQU $97DA
REPORT:
    LD HL,10 ; half a hundredth in twentieths, round exactly once
    LD A,($9606)
    LD DE,33
    OR A
    JR Z,PART_DONE
    LD B,A
PART_ADD:
    ADD HL,DE
    DJNZ PART_ADD
PART_DONE:
    LD DE,-20
    LD A,$FF
PART_DIV:
    INC A
    ADD HL,DE
    JR C,PART_DIV
    ; N groups of 60 frames take N seconds minus N hundredths.
    LD L,A
    LD H,0
    LD DE,($9607)
    OR A
    SBC HL,DE
    JR NC,CLOCK_READY
    LD BC,100
CLOCK_BORROW:
    DEC DE
    ADD HL,BC
    JR NC,CLOCK_BORROW
CLOCK_READY:
    PUSH DE
    LD DE,-1
    CALL DIV_BCD
    LD (PLAYED+3),A
    POP HL ; whole seconds
    PUSH HL
    LD DE,-3600
    CALL DIV_BCD
    LD (PLAYED),A
    LD DE,-60
    CALL DIV_BCD
    LD (PLAYED+1),A
    LD DE,-1
    CALL DIV_BCD
    LD (PLAYED+2),A
    CALL DRAW_CLOCK
    POP HL
    LD A,($942C)
    CP 19
    JP NZ,DRAW_RUN_SCORE
    LD A,180
    LD ($9465),A
    ; Clear the time award even when the target was missed.
    LD DE,TOTAL
    LD B,5
    XOR A
CLEAR_TOTAL:
    LD (DE),A
    INC DE
    DJNZ CLEAR_TOTAL
    LD DE,-TIME_LIMIT
    ADD HL,DE
    JR C,DRAW_TOTAL
    SBC HL,DE ; ADD had no carry
    LD DE,-100
    CALL DIV_BCD
    LD (ELAPSED+2),A
    LD DE,-1
    CALL DIV_BCD
    LD (ELAPSED+1),A
    LD HL,TARGET_BCD
    LD DE,ELAPSED
    LD B,3
    OR A
TIME_SUB:
    LD A,(DE)
    LD C,A
    LD A,(HL)
    SBC A,C
    DAA
    LD (DE),A
    INC HL
    INC DE
    DJNZ TIME_SUB
    ; Shift saved BCD hundredths right one digit, high byte first.
    ; Discard the partial tenth only after subtracting the displayed time.
    EX DE,HL
    XOR A
    LD B,3
TIME_TENTHS:
    DEC L
    RRD
    DJNZ TIME_TENTHS
    LD B,TIME_MULTIPLIER+1
    JR PAY_CHECK
PAY_ONCE:
    PUSH BC
    LD HL,ELAPSED
    PUSH HL
    LD DE,TOTAL
    CALL $069D
    POP HL
    CALL $069A
    POP BC
PAY_CHECK:
    DJNZ PAY_ONCE
DRAW_TOTAL:
    LD HL,TOTAL+4
    LD DE,$859A
    CALL $3BEF ; END_NUMBER
    JP $3C83 ; time bonus caption in fixed ROM
    ASSERT $ <= $A6C7
    DEFS $A6C7-$,0
    INCLUDE "../ending/congratulations.asm"
    ASSERT $ == $A700
    ENT

    DISP $A1C8
DRAW_CLOCK:
    LD HL,TIME_LABEL
    CALL DRAW_LABEL
    LD HL,PLAYED
    LD BC,$0301
CLOCK_PAIR:
    CALL $077F
    LD A,B
    AND 2
    RRCA
    OR $F8 ; B=3,2 selects colon. B=1 selects decimal point.
    SET 5,C
    CALL $0796
    RES 5,C
    RST $20
    INC L
    DJNZ CLOCK_PAIR
    JP $077F
DRAW_RUN_SCORE:
    LD HL,SCORE_LABEL
    CALL DRAW_LABEL
    CALL $06C0
    LD HL,4
    ADD HL,DE
    LD DE,$85C8
    JP $3BEF ; END_NUMBER
    ASSERT $ <= $A200
    DEFS $A200-$,0
    ENT
    DISP $A3C8
TIME_LABEL:
    DW $876B
    DB $FC,$88,$A5,$FF,$83,$6A,$E8,$34,$B0,$FF,$C4,$83,$9E ; TIME PLAYED
SCORE_LABEL:
    DW $86C8
    DB $C1,$03,$B2,$BF,$FF,$9E
    ASSERT $ == $A3DF
BONUS_LABEL:
    DW $86FA
    DB $FC,$88,$A5,$FF,$83,$E7,$B2,$29,$C3,$C1,$9E
TARGET_BCD:
    DB 0,TIME_SECONDS,TIME_HUNDREDS
DIV_BCD:
    XOR A
DIV_LOOP:
    ADD HL,DE
    JR NC,DIV_END
    ADD A,1
    DAA
    JR DIV_LOOP
DIV_END:
    SBC HL,DE
    RET
DRAW_LABEL:
    LD C,6
    JP $3C49
    ASSERT $ <= $A400
    DEFS $A400-$,0
    ENT
    ASSERT $ == $EE90
    INCLUDE "../ending/guide.asm"
