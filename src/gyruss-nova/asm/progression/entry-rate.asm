    ASSERT $ == SPEED_ENTRY_RATE_PREP
    INCLUDE "../progression/rates.asm"
    ASSERT $ == $0BC8
; B steps, C first virtual phase. Route and return shortcuts require
; a live player and FF actor. FE startup and every other state run in full.
    LD A,($9000)
    AND (IX+0)
    INC A
    JP NZ,ACTOR_LOOP
    LD A,(IX+10)
    CP 6
    JP Z,$27E0
    DEC A
    JP NZ,ACTOR_LOOP
    JP $3CA9
    DEFS $0BE7-$,0
