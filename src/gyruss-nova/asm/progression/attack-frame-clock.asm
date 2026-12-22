; The one-pass handlers do not index the old state-to-clock map.
; A6A3 reads a turn timer. A6A6 also serves spinner timers in A.
; Return the distance in B and saturate the remaining time at zero.
    ASSERT $ == $A6A3
    LD A,(IX+5)
    LD HL,SPEED_ENEMY_TICKS
    LD B,(HL)
    SUB B
    RET NC
    XOR A
    SCF ; Distinguish overshoot from landing exactly on zero.
    RET
