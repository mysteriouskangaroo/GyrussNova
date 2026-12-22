    INCLUDE "../progression/dispatch-policy.asm"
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
