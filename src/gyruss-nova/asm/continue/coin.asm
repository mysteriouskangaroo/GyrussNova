; Coin switches and service input share this debounced path before
; coinage conversion. The game dispatch below still runs on this tick.
OFFER_COIN:
    LD A,($942B)
    CP 3
    JR NZ,COIN_RETURN
    LD A,($942C)
    CP 8
    CALL Z,RESET_OFFER
COIN_RETURN:
    LD A,($9669)
    RET
RESET_OFFER:
    PUSH HL
    LD HL,$103D ; BCD ten, sixty ticks after this frame
    LD ($97C9),HL
    POP HL
    RET
