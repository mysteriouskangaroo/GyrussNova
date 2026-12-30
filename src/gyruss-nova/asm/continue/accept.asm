; Insert the completed run with blank initials before clearing its score.
; Preserve stage, survivors, opponent, high score and the selected player.
OFFER_ACCEPT:
    CALL $15A0
    CALL $06C0
    XOR A
    LD B,5
OFFER_CLEAR_SCORE:
    LD (DE),A
    INC E
    DJNZ OFFER_CLEAR_SCORE
    LD A,($9662)
    AND A
    LD HL,$9620
    JR Z,OFFER_REFILL
    LD L,$40
OFFER_REFILL:
    LD A,($9441)
    LD (HL),A
    SET 2,L
    LD (HL),0 ; milestone now relative to the new score
    CALL $55DC
    CALL $01D6
    ; The offer cleared all live objects. Solo resumes skip $38C6 because
    ; ordinary solo deaths retain the ring. Rehydrate the selected save
    ; now. A two-player restore also reapplies its side offset at $38C6.
    CALL $36E9
    JP $13F4 ; enter ordinary clear/restore without switching players
    DEFS $54EA-$,0
    ASSERT $ == $54EA
NAME_FINISH:
    LD ($941A),A
    LD A,120
    LD ($9465),A
    CALL $5DAA
    JP $080B
