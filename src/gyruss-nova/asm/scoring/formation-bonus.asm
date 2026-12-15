; Requested per-life regular-formation bonus.961E is the unused tail of the
; native32-byte per-player stage block; native saves restore it independently.
; Preserve935D's PER-WAVE kill count:35FA uses it for formation/orb scheduling.
    ASSERT $ == $2A8D
NOVA_FORMATION_BONUS:
    LD HL,$935D
    INC (HL)
    LD HL,$961E
    LD A,(HL) ; Current award index0..8:1000+500*index.
    CP 8
    JR NC,NOVA_FORMATION_BONUS_CAPPED
    INC (HL) ; Advance NEXT award, saturating at5000; no wave reset.
NOVA_FORMATION_BONUS_CAPPED:
    JP $2ACA
    ASSERT $ == $2A9D
NOVA_FORMATION_BONUS_GLYPHS:
    DB $2B,$2C,$2D,$2E,$2F,$56,$57,$81,$95
    ASSERT $ == $2AA6
NOVA_FORMATION_BONUS_DEATH_RESET:
    LD ($919E),A ; Replay original0917; A=0 from0910/4AD2.
    LD ($961E),A ; Reset only the current player's next award before saving.
    RET
    DEFS $2AAF-$,$00
    ASSERT $ == $2AAF
