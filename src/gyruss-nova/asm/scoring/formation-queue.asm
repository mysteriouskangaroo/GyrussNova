; Each player's total stage advances once per wave and survives death.
; Chance stages 3,7,...,23,27,31,35 give indices 0..8. The planet
; selector at $4F3F repeats after Earth and cannot drive this award.
    ASSERT $ == $2ABD
NOVA_CHANCE_FORMATION_BONUS:
    CALL $5A93
    RRCA
    RRCA
    AND $3F
    CP 8
    JR C,NOVA_FORMATION_BONUS_QUEUE
    LD A,8
    ASSERT $ == $2ACA
NOVA_FORMATION_BONUS_QUEUE:
    LD B,A
    LD HL,NOVA_FORMATION_BONUS_GLYPHS
    RST $08
    LD (IY+1),A
    LD A,B
    INC A
    LD B,A ; Queue index+1 half-thousands here, one more at native2B2C.
    LD DE,$0406 ; Native500-point award; native BCD/high-score/extra-life path.
NOVA_FORMATION_BONUS_HALF_THOUSANDS:
    RST $38
    DJNZ NOVA_FORMATION_BONUS_HALF_THOUSANDS
    JP $2B2C ; Same single-sprite popup state, colors, duration and cleanup.
    DEFS $2ADF-$,$00
    ASSERT $ == $2ADF
