; Owned $5552-$556D. Queue eligibility and native central gate.
ENTRY_CLOCK_CAPTION:
    LD HL,$9B2C
    LD A,(HL)
    AND A
    RET Z ; Never wrap zero back to255.
    DEC (HL) ; One tick per video NMI, including while geometry is queued.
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
