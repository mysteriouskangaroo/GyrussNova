; Cold state initialization, preserving displaced watchdog store and AF.
ENTRY_WARNING_COLD_STATE:
    PUSH AF
    XOR A
    LD ($9B03),A
    LD ($9B0E),A
    POP AF
    LD ($C000),A
    RET
    DEFS $5561-$,$00
    ASSERT $ == $5561
ENTRY_CENTRAL_GATE:
    ; Follow the actual route until its first outward24px crossing. Native
    ; E000 radius parameters168..165 are24..25px; at most1px overshoot.
    LD A,(IY+0)
    CP 169
    CCF
    RET C
    LD E,24
    JP ENTRY_PROJECT_RADIUS
    ASSERT $ <= $556E
    DEFS $556E-$,$00
