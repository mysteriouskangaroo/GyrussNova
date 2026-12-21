    ASSERT $ == SPEED_ENTRY_RATE_PREP
    INCLUDE "../progression/rates.asm"
    ASSERT $ == $0BC8
    INCLUDE "../progression/schedule-policy.asm"
    DEFS $0BE7-$,0
