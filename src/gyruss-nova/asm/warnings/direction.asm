;422B..4250. Called once while queuing, before bin/wave/storage composition.
; E=catalog ID; D=shared bin index; C=random selector. Preserve C/D/E.
; Phase1 means2 WARPS TO GO. Other phases keep the sampled random direction.
ENTRY_WAVE_DIRECTION:
    LD A,($960B)
    AND 3
    CP 1
    RET NZ
    LD A,E
    AND 7
    INC A
    LD B,A
    LD A,E
    RRCA
    RRCA
    RRCA
    AND 3
    LD HL,ENTRY_CCW_MASK
    RST $08
ENTRY_DIRECTION_BIT:
    RRCA
    DJNZ ENTRY_DIRECTION_BIT
    AND $80
    LD ($9B01),A
    RET
; One bit/regular catalog ID: negate original first-stream angular motion
; iff (arrow_offset<0) XOR original first-route-bit7. The phase1 reflection
; already reverses it, so this produces a negative/outgoing CCW sweep.
; Storage aliases are composed later and must not be counted twice.
ENTRY_CCW_MASK:
    DB $5C,$99,$FA
    ASSERT $ <= $4251
    DEFS $4251-$,$00
