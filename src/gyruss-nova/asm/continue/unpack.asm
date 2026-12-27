; One expansion per chosen batch. HL = descriptor in, HL = count in RAM out.
; Primary forecasts and launch share $97D0. Secondary launches consume it
; synchronously after primary entry. Preserve both index registers and
; the alternate bank. No extra work in the actor movement loop.
UNPACK_BATCH:
    EXX
    PUSH BC
    PUSH DE
    PUSH HL
    EXX
    LD A,(HL)
    INC HL
    LD C,(HL)
    INC HL
    PUSH HL
    EXX
    LD H,$16
    POP DE
    EXX
    LD L,A
    LD H,$53
    LD A,(HL)
    INC L
    LD DE,$97D0
    LD (DE),A
    INC E
    LD B,A
    SRL A
    PUSH AF
    LD A,B
    INC A
    SRL A
    LD B,A
    CALL BATCH_BASE
    LD A,1
    CALL BATCH_STREAM
    POP AF
    LD B,A
    CALL BATCH_BASE
    EXX
    LD A,(DE)
    EXX
    CALL BATCH_STREAM
    EXX
    POP HL
    POP DE
    POP BC
    EXX
    LD HL,$97D0
    RET
BATCH_STREAM:
    PUSH AF
    LD A,(HL)
    INC L
    EXX
    LD L,A
    LD A,(HL)
    ADD A,B
    INC L
    EXX
    LD (DE),A
    INC E
    EXX
    LD A,(HL)
    ADD A,C
    EXX
    LD (DE),A
    INC E
    POP AF
    LD (DE),A
    INC E
    ADD A,C
    DJNZ BATCH_STREAM
    RET
