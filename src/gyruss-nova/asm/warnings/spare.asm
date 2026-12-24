; Owned $5552-$556D. Queue eligibility and native central gate.
ENTRY_CLOCK_CAPTION:
    LD A,($9B03)
    AND A
    RET Z ; Only visible cues own a running lifetime.
    LD HL,$9B2C
    DEC (HL) ; One tick per serviced update. Missed NMIs can extend display time.
    RET NZ
    JP $56EF ; Erase artwork only; retain queued geometry and published-state2.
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
