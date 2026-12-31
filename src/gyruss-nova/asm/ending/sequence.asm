; Results cleanup at 0D6B is the only entry. State 18 still goes to
; 0CF7 for all 255 ticks. State 19 is now the separate ending phase.
END_CHECK:
    LD A,($9609)
    CP 71 ; Third Earth bonus, stage 72. Only its results enter the ending.
    JP NZ,$0DBA
    LD A,($9669)
    AND A
    JP Z,$0DBA
    CALL TIME_REQUEST ; Clear objects and load the time report.
    CALL $0ECB ; Retire the player pieces before the Earth sprites.
    CALL $01D6 ; Begin the native row-at-a-time clear.
    LD A,19
    LD ($942C),A
    JP $5DB6 ; Reuse the opening fanfare.
    ASSERT $ == $3B91
END_TICK:
    ; Keep the result screen's star layers moving during the clear, payout
    ; and final score. The Earth sprites end at 985F, below the idle views.
    CALL $3831
    LD A,($9408)
    AND A
    JR Z,END_TALLY
    CALL $0207
    RET NZ
    CALL $4CEA ; Native Earth tile patch plus its eighteen sprite records.
    LD HL,$9300 ; Player shots are inactive until the next turn.
    LD BC,$0501 ; Clear five bytes and select the first text color.
    XOR A
END_ZERO:
    LD (HL),A
    INC HL
    DJNZ END_ZERO
    LD HL,$A6C7 ; Congratulations text on the time page.
    CALL END_THREE
    LD HL,END_SECOND
    LD C,6
    CALL END_TWO
    LD C,5
    CALL END_LINE
    LD A,$25
    LD ($81B8),A ; Bank 1 equals sign, x16.
    CALL $1462
    LD C,1 ; END_ZERO left B=0 and the text writers preserve it.
    CALL $4311 ; Save the original reserve count on screen before paying it.
    CALL TIME_SHOW
    JR END_AMOUNT
END_TALLY:
    LD HL,$9600
    LD A,(HL)
    AND A
    JR Z,END_HOLD
    DEC (HL)
    JR Z,END_HOLD ; One live ship is not a spare.
    ; Pay one reserve per refresh. Use normal carry/high-score/display,
    ; without the gameplay milestone check at 1617.
    LD HL,END_POINTS
    PUSH HL
    CALL $069A
    POP HL
    LD DE,$9300
    CALL $069D ; Same BCD carry logic, skip score commit for scratch RAM.
END_AMOUNT:
    LD HL,$9304
    LD DE,$8598
END_NUMBER:
    ASSERT $ == $3BEF
    LD C,1
    JP $0771
END_HOLD:
    LD A,($9400)
    AND 3
    RET NZ
    LD HL,$9465
    DEC (HL)
    JR Z,END_RETURN
    LD A,(HL)
    CP 150
    RET NZ
    LD HL,END_FINAL
    LD C,5
    CALL END_LINE
    CALL $06C0
    LD HL,4
    ADD HL,DE
    LD DE,$867D
    JR END_NUMBER
END_RETURN:
    CALL $4E92
    CALL $3AF2
    CALL $5DD4
    LD HL,$9609
    INC (HL) ; Only now is the last board complete.
    LD A,($9662)
    INC A
    RRCA
    RRCA
    RRCA
    LD L,A ; Select 9620 or 9640.
END_RETIRE:
    LD (HL),0 ; Retire only this player. 13D1 checks the other save.
    LD A,8
    LD ($942C),A
    JP $427A ; Native qualification, initials and two-player handoff.
END_THREE:
    CALL END_LINE
END_TWO:
    CALL END_LINE
    JR END_LINE
    ASSERT $ <= $3C41
    DEFS $3C41-$,0
