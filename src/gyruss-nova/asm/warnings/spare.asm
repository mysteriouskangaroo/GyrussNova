; Owned $5552-$556D. Queue eligibility and native central gate.
ENTRY_CLOCK_CAPTION:
    LD A,($9B03)
    AND A
    RET Z ; Only visible cues own a running lifetime.
    LD HL,$9B2C
    DEC (HL) ; One tick per serviced update. Missed NMIs can extend display time.
    RET NZ
    JP $56EF ; Erase artwork only; retain queued geometry and published-state2.
    ASSERT $ == $555F
ENTRY_CENTRAL_GATE:
    ; Test the selected stream before its first bend at the parked ring.
    CALL ENTRY_CENTER_PROFILE
ENTRY_TEST_RADIUS:
    LD A,(IY+0)
    CP D
    CCF
    RET C
    JP ENTRY_PROJECT_RADIUS
    ASSERT $ <= $556E
    DEFS $556E-$,$00
