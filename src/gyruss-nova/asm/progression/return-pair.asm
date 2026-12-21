; Two regular return ticks. Only a first-tick steering phase could land
; the enemy, change direction or paint. Leave those cases to the full loop.
    ASSERT $ == $27E0
RETURN_PAIR:
    LD A,B
    CP 2
    JP NZ,ACTOR_LOOP
    LD A,(IX+15)
    XOR C
    AND 3
    JP Z,ACTOR_LOOP
    PUSH BC
    CALL $4F16
    POP BC
    INC C
    LD A,C
    LD ($9400),A
    CALL RETURN_RING
    JP SPEED_RESTORE
