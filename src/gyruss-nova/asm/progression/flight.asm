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
    LD A,(IX+7)
    AND A
    JR NZ,FLIGHT_STEP
    CALL $26EF
    LD A,(IX+10)
    DEC A
    JP NZ,$26DC ; A terminator finishes its last step, then relinquishes control.
    LD A,(IX+7)
FLIGHT_STEP:
    LD HL,SPEED_ENTRY_TICKS
    SUB (HL)
    JR C,FLIGHT_TURN
    LD (IX+7),A
    LD B,(HL)
    DEC B ; 0 or 1 selects two or four regular increments.
    LD A,($91AE)
    AND A
    JP NZ,$4998
    CALL $4F1D
    JP $26E9 ; One real-frame shot and pose decision.
FLIGHT_TURN:
    ; One tick left on this heading and two due. Use the first
    ; vector without painting, then read the next heading normally.
    DEC (IX+7)
    CALL $4F16
    JP $26D5
