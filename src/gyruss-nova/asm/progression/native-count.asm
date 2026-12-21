; Native-only live actor continuation from 4905, after testing FF.
; Count the actor once, then enter 0BEC after its duplicate activity test.
    LD HL,$922E
    INC (HL)
    JP $0BF6
