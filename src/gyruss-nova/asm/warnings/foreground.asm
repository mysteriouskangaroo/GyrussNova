; Owned $5399-$53D8; source-defined warning implementation.
ENTRY_SECONDARY_SETUP:
    PUSH HL
    CALL $047A
    JP $53FD
    DEFS $53A1-$,$00
ENTRY_FOREGROUND:
    LD A,($9B0E)
    CP 1
    JP NZ,$05F7
    CALL $02D2 ; ENTRY_RESOLVE_BATCH
    CALL ENTRY_FORECAST
    LD ($9B10),HL
    CALL ENTRY_ARROW_CODE
    LD ($9B19),A
    LD A,($9B05)
    AND 2
    JP Z,ENTRY_FORECAST_READY
    LD HL,($9B0C)
    DEC HL
    LD A,(HL) ; Source count, including both original stream origins.
    INC A
    SRL A
    LD E,A
    ADD A,A
    ADD A,E
    INC HL
    RST $18
    JP ENTRY_FOREGROUND_SECOND

    ASSERT $ <= $53D0
    DEFS $53D0-$,$00
ENTRY_SEPARATE_ORIGINS:
    LD HL,$9B1A
    LD A,(HL)
    XOR 1 ; Adjacent row within the same32-row column; no edge wrap.
    LD (HL),A
    RET
    DEFS $53D9-$,$00
    ASSERT $ == $53D9
