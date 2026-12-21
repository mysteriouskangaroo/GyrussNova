; Select the clock once. A single logical tick can enter the native
; dispatcher directly whenever the selected phase is already live.
    LD L,LOW SPEED_ENTRY_TICKS
    LD A,($91AE)
    AND A
    JR NZ,SPEED_ACTOR_SELECTED
    LD A,(IX+10)
    LD HL,SPEED_STATE_TABLE
    ; The packed clock map has 13 low-byte offsets. Both four-byte
    ; records live on page 9E. No general indexed lookup or page carry.
    ASSERT HIGH SPEED_STATE_TABLE == HIGH (SPEED_STATE_TABLE+12)
    ADD A,L
    LD L,A
    LD L,(HL)
SPEED_ACTOR_SELECTED:
    LD H,HIGH SPEED_ENTRY_TICKS
    ASSERT HIGH SPEED_ENTRY_TICKS == HIGH (SPEED_ENEMY_TICKS+2)
    LD B,(HL)
    INC L
    INC L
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
