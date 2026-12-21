    ASSERT $ == SPEED_ENTRY_RATE_PREP
    INCLUDE "../progression/rates.asm"
    ASSERT $ == $0BC8
; B is the step count, C the first virtual frame. Only enter the combined
; step on a live ship and a normal, straight formation segment. A turn or
; transition when the timer runs out belongs to the FOLLOWING step.
TRY_STRAIGHT:
    LD A,($9000)
    AND (IX+0)
    INC A
    RET NZ
    LD A,(IX+10)
    DEC A
    RET NZ
    LD A,(IX+7)
    SUB B
    RET C
    LD D,A
; Normal art repaints on slot phase. Never skip an intermediate paint.
    LD A,(IX+15)
    SUB C
    AND 7
    INC A
    CP B
    RET C
    JP $A6F5
    ASSERT $ == $0BE7
