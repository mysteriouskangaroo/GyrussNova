; Preload a segment only at its own boundary. Native 26EF handles
; reflection, FF/FE transitions and route position. A terminator must
; finish the tick it started, even when it changes the state.
    ASSERT $ == $3CA9
PAIR_ENTRY:
    LD A,(IX+7)
    AND A
    JR NZ,PAIR_DURATION
    PUSH BC
    CALL $26EF
    POP BC
    LD A,(IX+10)
    DEC A
    JR NZ,PAIR_TRANSITION
    LD A,(IX+7)
PAIR_DURATION:
    SUB B
    JR C,PAIR_SPLIT
    LD D,A
    LD A,(IX+15)
    SUB C
    AND 7
    INC A
    CP B
    JR C,PAIR_SPLIT
    LD (IX+7),D
    LD A,B
    ADD A,C
    DEC A
    JP $1EFB
; A turn between ticks needs both vectors. A phase match also needs
; its actual intermediate coordinates. Neither needs a second actor
; dispatch or an intermediate firing attempt.
PAIR_SPLIT:
    LD A,B
    CP 2
    JP NZ,ACTOR_LOOP
    LD A,($91AE)
    AND A
    JR NZ,PAIR_TRANSITION
    DEC (IX+7)
    PUSH BC
    CALL $4F16
    POP BC
    LD A,(IX+15)
    XOR C
    AND 7
    PUSH BC
    CALL Z,NOVA_DEFAULT_ART
    POP BC
    INC C
    LD A,C
    LD ($9400),A
    CALL $26D5
    JP SPEED_RESTORE
PAIR_TRANSITION:
    LD A,1
    LD (SPEED_EXTRA),A
    LD A,C
    LD ($9400),A
    PUSH BC
    CALL $26DC
    POP BC
    INC C
    DEC B
    JP ACTOR_LOOP
