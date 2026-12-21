; Select the clock once. A single logical tick can enter the native
; dispatcher directly whenever the selected phase is already live.
    LD HL,SPEED_ENTRY_TICKS
    LD A,($91AE)
    AND A
    JR NZ,SPEED_ACTOR_SELECTED
    LD A,(IX+10)
    LD HL,SPEED_STATE_TABLE
    RST $08
    LD L,A
    LD H,$9E
SPEED_ACTOR_SELECTED:
    LD B,(HL)
    INC HL
    INC HL
    LD C,(HL)
    INC C
    LD A,B
    DEC A
    JP NZ,$0BC8
    LD A,($9400)
    CP C
    JP Z,$0BEC
    LD A,C
    LD ($9400),A
    CALL $0BEC
    JP SPEED_RESTORE
    DEFS ACTOR_LOOP-$,0
    ASSERT $ == ACTOR_LOOP
SPEED_ACTOR_LOOP:
    LD A,B
    SRL A
    LD (SPEED_EXTRA),A
    LD A,C
    LD ($9400),A
    PUSH BC
    CALL $0BEC
    POP BC
    INC C
    DJNZ SPEED_ACTOR_LOOP
    JP SPEED_RESTORE
