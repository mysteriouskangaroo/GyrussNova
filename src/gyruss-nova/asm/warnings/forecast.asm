; Owned $52EB-$5328; source-defined warning implementation.
ENTRY_FORECAST:
    LD IX,$9B24
    XOR A
    LD (IX+6),A
    LD (IX+7),A
    ; Only route segment/clock need zeroing. Fractions, route, state and shadow
    ; are initialized below; native entry helpers never consume other fields.
    LD IY,$9B08
    CALL $027B
    CALL $0454
    LD (IY+3),A
    LD (IY+0),$FF
    INC HL
    CALL $0474
    LD (IX+5),A
    LD (IX+10),1
    CALL $549E
    JP ENTRY_FORECAST_TICK

    ASSERT $ <= $5318
    DEFS $5318-$,$00
; Second stream starts at ceil(actor_count/2), including8-actor inner pairs.
ENTRY_SECOND_PHASE_SOURCE:
    LD A,($91FE)
    INC A
    AND $FE
    ADD A,A
    ADD A,A
    ADD A,A
    ADD A,L
    LD L,A
    JP $5666
    ASSERT $ <= $5329
    DEFS $5329-$,$00
