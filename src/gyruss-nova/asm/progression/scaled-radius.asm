; Both counters have identical tails from INC (HL) through the
; continuation at 11F6, with the counter already selected by HL.
    ASSERT $ == $119F
    JR $11DF
    ASSERT $ == $11A1
    LD L,(IX+3)
    LD H,(IY+0)
    INCLUDE "../progression/radius-increments.asm"
    LD (IY+0),H
    LD (IX+3),L
    RET
    DEFS $11B8-$,0
