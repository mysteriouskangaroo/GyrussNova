; Native chance-stage formation awards stay1000/1500/2000/2500/3000/3000
; by planet; they do not consume or advance the per-life regular bonus.
    ASSERT $ == $2ABD
NOVA_CHANCE_FORMATION_BONUS:
    CALL $4F3F
    RRCA
    RRCA
    AND $3F
    CP 5
    JR C,NOVA_FORMATION_BONUS_QUEUE
    LD A,4
    ASSERT $ == $2ACA
NOVA_FORMATION_BONUS_QUEUE:
    LD B,A
    LD HL,$2A9D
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
