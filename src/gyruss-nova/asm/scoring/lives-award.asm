; Check the selected player's cumulative score while playing or paying a bonus.
; The saved player byte 9604 holds the last paid milestone in thousands, mod 100.
; BCD subtraction handles 99->00 (including millions and the full score wrap).
; The game checks much more often than every 100,000 points. Pay at most once
; per check, advancing by exactly the interval so overshoot is never lost.
    ASSERT $ == $1617
LIFE_EXTRA:
    LD A,($9669)
    AND A
    RET Z
    LD A,($9443)
    AND A
    RET Z ; No extra lives.
    LD HL,LIFE_INTERVALS
    RST $08
    LD C,A
    CALL SCORE_PLAYER_START
    INC DE
    LD A,(DE)
    LD B,A
    INC DE
    LD A,(DE)
    XOR B
    AND $0F
    XOR B ; High nibble = thousands, low nibble = tens of thousands.
    RRCA
    RRCA
    RRCA
    RRCA
    LD HL,$9604
    SUB (HL)
    DAA
    CP C
    RET C
    LD A,(HL)
    ADD A,C
    DAA
    LD (HL),A ; Consume this milestone even at the life cap.
    LD L,0
    LD A,(HL)
    INC A
    RET Z
    LD (HL),A
    JP LIFE_NOTIFY
    ASSERT $ == $164A
MARK_STAGE_DEATH:
    RRA ; 80 after one death, C0 after two or more. Bit 7 gates survival awards.
    LD (HL),A
    ASSERT $ == $164C
LIFE_DEBIT:
    LD L,0
    LD A,(HL)
    AND A
    RET Z ; Repeated debit at zero cannot underflow.
    DEC (HL)
    RET
    ASSERT $ == $1653
LIFE_INTERVALS:
    DB $00,$25,$50,$75 ; BCD thousands per life, indexed by 9443.
LIFE_NOTIFY:
    LD D,6
    RST $38
    JP $5DA4 ; Native HUD request and extra-life sound.
; Called only at the 255 -> 0 stage transition with HL=$9609.
    ASSERT $ == $165D
    LD L,$1E
    SET 7,(HL) ; Player-local flag lasts until new-game initialization.
    RET
    ASSERT $ == $1662
