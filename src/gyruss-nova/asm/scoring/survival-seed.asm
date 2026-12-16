; Seed twelve real background targets; preserve global actor tails.
    ASSERT $ == $39F7
SURV_SEED:
    LD IX,$90B0
    LD IY,$9860
    LD BC,$0C00
SURV_SEED_LOOP:
    PUSH BC
    LD (IX+0),$FF
    LD (IX+1),$40
    LD (IX+9),C
    CALL SURV_COORDS
    LD A,($9475)
    ADD A,(IX+12)
    LD (IY+3),A
    LD A,($9476)
    ADD A,(IX+13)
    LD (IY+0),A
    CALL $5100 ; Initialize code/color from the completed output angle now.
    LD DE,16
    ADD IX,DE
    LD DE,4
    ADD IY,DE
    POP BC
    INC C
    DJNZ SURV_SEED_LOOP
    JP $5136 ; Reserve12 identities/reset native candidate group; no cohort.
    ASSERT $ == $3A37
SURV_COORDS EQU $50ED
