;4194..41DE replaces the native unrolled15-byte parameter copy.
; DE still points to the selected native record. RST08 preserves DE.
; Cache one packed profile from the native zero-based total-stage byte.
    CALL $0DDB ; TUNING_STAGE, including player-local counter rollover.
    LD B,$FF
NOVA_LOOP_DIVIDE:
    INC B
    SUB 24
    JR NC,NOVA_LOOP_DIVIDE
    LD A,B
    LD HL,$4122
    RST $08
    LD ($9B2D),A
    CALL PROG_STAGE_PREP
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
    ASSERT $ == PROG_EARLY_PREP
; New-stage READY setup has completed cleanup and has little other work.
; DE=FFFF requests vectors/profile only. Preserve the original sound argument;
; STAGE_PREP discards its own4194 continuation for this declared sentinel.
    PUSH DE
    LD DE,$FFFF
    CALL $4194
    POP DE
    LD D,5
    RST $38
    RET
    ASSERT $ <= $41DF
    DEFS $41DF-$,$00
