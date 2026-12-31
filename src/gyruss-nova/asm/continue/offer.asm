; Draw the two choices with the native font. The matching player
; numeral is shared by the cancellation and paid/free actions.
OFFER_DRAW:
    LD DE,$8613
    LD HL,$97CA
    LD C,$0D
    CALL $077F
    LD DE,$8776
    LD C,6
    CALL OFFER_BLINK
    LD DE,$85D6
    LD HL,$9440 ; Free play or an available credit.
    LD A,($9406)
    OR (HL)
    LD HL,OFFER_ADD
    JP Z,$07EF
    LD A,($9400)
    AND $10
    JR Z,OFFER_BLINK
    LD C,1
OFFER_BLINK:
    LD A,($9662)
    INC A
    CALL $078E
    RST $20
    LD HL,OFFER_START_TEXT
    JP $07EF
