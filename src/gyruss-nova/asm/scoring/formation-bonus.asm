; Requested per-life regular-formation bonus.961E is the unused tail of the
; native32-byte per-player stage block; native saves restore it independently.
; Preserve935D's PER-WAVE kill count:35FA uses it for formation/orb scheduling.
    ASSERT $ == $2A8D
NOVA_FORMATION_BONUS:
    LD HL,$935D
    INC (HL)
    LD HL,$961E
    LD A,(HL) ; Current award index0..8:1000+500*index.
    AND $7F ; Bit 7 is independent of the regular streak.
    CP 8
    JR NC,NOVA_FORMATION_BONUS_CAPPED
    INC (HL) ; Advance NEXT award, saturating at5000; no wave reset.
NOVA_FORMATION_BONUS_CAPPED:
    JR NOVA_FORMATION_BONUS_QUEUE
    ASSERT $ == $2A9E
NOVA_FORMATION_BONUS_GLYPHS:
    DB $2B,$2C,$2D,$2E,$2F,$56,$57,$81,$95
    ASSERT $ == $2AA7
NOVA_FORMATION_BONUS_DEATH_RESET:
    LD HL,$961E
    LD A,(HL)
    AND $80
    LD (HL),A
    RET
    DEFS $2AAF-$,$00
    ASSERT $ == $2AAF
