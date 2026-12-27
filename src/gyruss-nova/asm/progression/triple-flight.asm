; One dispatch per FF actor. The frame clock converts the workbook
; percentage to a travel budget. Consume it in one vector operation
; unless the path actually changes direction. The player-death path,
; independent attackers and ring steering keep their ordinary cadence.
; When H is accelerated, their own handlers read SPEED_ENEMY_TICKS.
    ASSERT $ == SPEED_ACTOR
    JP NZ,$0BF6
    LD A,(IX+10)
    CP 1
    JP C,$27E0
    ; States 2+ already have their table index in A. Skip the duplicate
    ; IX+10 read and state-1 check, retaining the native RST dispatch.
    JP NZ,$2540
    LD HL,SPEED_ENTRY_TICKS
    LD B,(HL)
    ASSERT $ == $A6CD
FLIGHT_NEXT:
    LD A,(IX+7)
    AND A
    JR NZ,FLIGHT_STEP
    PUSH BC
    CALL $26EF
    POP BC
    LD A,(IX+10)
    DEC A
    JP NZ,$26DC ; A terminator owns its last move, even with ticks left.
    LD A,(IX+7)
FLIGHT_STEP:
    SUB B
    JR C,FLIGHT_TURN
    LD (IX+7),A
    DEC B ; A Chance batch can also supply 2 (three increments).
    LD A,($91AE)
    AND A
    JP NZ,$316D
    CALL $4F1D
    JP $26E9
FLIGHT_TURN:
    ; One or two steps precede a turn. Move without firing or painting,
    ; then spend the balance on the next heading. Never redispatch.
    DEC (IX+7)
    PUSH BC
    CALL $4F16
    POP BC
    DJNZ FLIGHT_NEXT ; SUB borrowed, so B was at least 2.
