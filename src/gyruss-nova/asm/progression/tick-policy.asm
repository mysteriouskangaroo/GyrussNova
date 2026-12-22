    INCLUDE "../progression/general-tick.asm"
    DEFS SPEED_RESTORE-$,0
    LD A,(SPEED_REAL)
    LD ($9400),A
    RET
