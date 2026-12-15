;4194..41DE replaces the native unrolled15-byte parameter copy.
; DE still points to the selected native record. RST08 preserves DE.
; Cache one packed profile from the native zero-based total-stage byte.
    LD A,($9609)
    LD B,$FF
NOVA_LOOP_DIVIDE:
    INC B
    SUB 24
    JR NC,NOVA_LOOP_DIVIDE
    LD A,B
    LD HL,$4122
    RST $08
    LD ($9B2D),A
    LD HL,NOVA_PARAMETER_DESTINATIONS
NOVA_PARAMETER_COPY:
    LD A,(HL)
    LD C,A
    AND 3
    OR $90
    LD B,A
    LD A,C
    OR $0F
    DEC A
    LD C,A
    LD A,(DE)
    LD (BC),A
    INC DE
    INC HL
    LD A,L
    CP LOW NOVA_PARAMETER_DESTINATIONS_END
    JR NZ,NOVA_PARAMETER_COPY
    DEC DE
    LD A,(DE) ; Preserve native final A/DE; callers do not consume BC/HL/flags.
    RET
NOVA_PARAMETER_DESTINATIONS:
    DB $50,$A0,$D0,$A2,$11,$90,$80,$70,$21,$D1,$10,$41,$02,$D2,$E2
NOVA_PARAMETER_DESTINATIONS_END:
    ASSERT HIGH NOVA_PARAMETER_DESTINATIONS == HIGH NOVA_PARAMETER_DESTINATIONS_END
    ASSERT $ <= $41D0
    DEFS $41D0-$,$00
; HL is the native vector. Zero inherits it without changing geometry.
NOVA_LOOP_FORMATION_VECTOR:
    LD A,($9B2D)
NOVA_LOOP_VECTOR:
    AND 3
    RET Z
    ADD A,A
    ADD A,A ; Codes1/2/3 -> native44A2 indices4/8/12:160/170/180 units.
    LD HL,$44A2
    RST $10
    EX DE,HL
    RET
    ASSERT $ <= $41DF
    DEFS $41DF-$,$00
