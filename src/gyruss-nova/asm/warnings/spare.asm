; Owned $5552-$556D. Queue eligibility and native central gate.
ENTRY_CLOCK_CAPTION:
    CP 2 ; Shared eligibility returns2 for active7/17; captions publish directly.
    JP NZ,$03B8
    ; A fast natural departure/partial clear may beat the fixed countdown.
    LD A,($913E)
    CP 3
    JP C,$03B8
    JR $559E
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
