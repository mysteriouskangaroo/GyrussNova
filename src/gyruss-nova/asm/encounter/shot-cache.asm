; Only deterministic factors are shared. The native per-shot refresh
; samples and bounded mappings still run for each opportunity.
; Cache keys include the current coefficient, so table reloads and
; alternating players need no invalidation. Zero coefficients bypass us.
    ASSERT $ == $3D79
SHOT_CONE_PRODUCT:
    PUSH DE
    LD D,A
    LD HL,($9E3C)
    OR A
    SBC HL,DE
    JR Z,SHOT_CONE_HIT
    LD ($9E3C),DE
    CALL TUNE_MUL
    LD A,H
    LD ($9E3E),A
    POP DE
    RET
SHOT_CONE_HIT:
    LD A,($9E3E)
    LD H,A
    POP DE
    RET
    DEFS $3D99-$,0
; Cache ceil(velocity low byte * coefficient / 256). Caller restores DE.
    ASSERT $ == $3D99
SHOT_SPEED_PRODUCT:
    LD D,A
    LD HL,($9E4C)
    OR A
    SBC HL,DE
    JR Z,SHOT_SPEED_HIT
    LD ($9E4C),DE
    CALL TUNE_MUL
    LD A,L
    AND A
    JR Z,SHOT_SPEED_EXACT
    INC H
SHOT_SPEED_EXACT:
    LD A,H
    LD ($9E4E),A
    RET
SHOT_SPEED_HIT:
    LD HL,($9E4D) ; H is the result. The caller only reads H.
    RET
