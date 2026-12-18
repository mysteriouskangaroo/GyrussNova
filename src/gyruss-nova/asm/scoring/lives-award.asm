; Native public extra-life entry1617, same threshold tables and per-player latch.
; SCORE_PLAYER_START selects relocated P1/P2 score. Only low six-digit schedule
; matching is changed in representation, as in the existing eight-character mod.
    ASSERT $ == $1617
LIFE_EXTRA:
    LD A,($9669)
    AND A
    RET Z
    LD A,($9443)
    RRCA
    LD HL,$1653
    JR NC,LIFE_THRESHOLD_READY
    LD HL,$4BF3
LIFE_THRESHOLD_READY:
    LD C,(HL)
    LD B,0
    INC HL
    CALL SCORE_PLAYER_START
    INC DE
    INC DE
    LD A,(DE)
    CPIR
    LD HL,$9604
    JR NZ,LIFE_THRESHOLD_CLEAR
    BIT 0,(HL)
    RET NZ
    INC (HL) ; Bit0 is known clear: sets it without carrying into other bits.
    LD L,0 ; H=96; active player's total life count, including the current ship.
    LD A,(HL)
    INC A
    RET Z ;255 stays255. Latch is consumed, with no redraw/sound award packet.
    LD (HL),A
    LD D,6
    RST $38
    JP $5DA4 ; Unchanged native extra-life sound command.
LIFE_THRESHOLD_CLEAR:
    RES 0,(HL)
    RET
;091F's three-byte call replaces LD L,0 / DEC(HL). Return Z when zero is
;exhausted; native PUSH AF / save / turn switch / game-over consumes that flag.
LIFE_DEBIT:
    LD L,0
    LD A,(HL)
    AND A
    RET Z ; A repeated debit at zero cannot underflow to255.
    DEC (HL)
    RET
    ASSERT $ == $1653
