; A launch with B ticks left can fly before this frame ends.
    ASSERT $ == $A64B
    PUSH BC
    CALL $26C8
    POP BC
    JP $A6CD ; FLIGHT_NEXT
; State 4 keeps the regular exit vector outside Chance. For a Chance
; exit the clock stays live until retirement. The caller paints once.
    ASSERT $ == $A653
    LD A,($91AE)
    AND A
    JP Z,$4F16
    LD A,(SPEED_ENTRY_TICKS)
    JP $4998
