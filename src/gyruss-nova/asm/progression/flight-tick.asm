; Only the high two fraction bits are needed for quarter steps.
; Overflow selects a second step. No independent phase is consumed.
    RRCA
    RRCA
    LD HL,SPEED_ENTRY_FRACTION
    ADD A,(HL)
    LD (HL),A
    LD A,1
    ADC A,0
    INC HL
    LD (HL),A
    RET
