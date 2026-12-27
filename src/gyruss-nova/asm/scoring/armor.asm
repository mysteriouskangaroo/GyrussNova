; Two bytes per ordinary identity just above the encounter payload.
; 9780..97C7, alternating P1/P2. No slot scan, no writes to saved ring
; records, no dependency on which moving slot launches the next dive.
; 00 incoming, 01 rolled ordinary, 81 bright, 80 dark, 7F spent.
; Bit 7 means armored. Each successful volley removes exactly one layer.
    ASSERT $ == $3DC1
ARMOR_HIT:
    PUSH HL
    LD A,L
    ADD A,9
    LD L,A
    LD C,(HL)
    INC L
    LD A,(HL)
    CP 7                  ; Spinner/orb states reuse ordinary IDs.
    JR NC,ARMOR_KILL
    LD A,C
    CP 36
    JR NC,ARMOR_KILL
    CALL ARMOR_ADDRESS
    BIT 7,(HL)
    JR Z,ARMOR_KILL
    ; Damage only. The caller awards one hit at the current pool's rate,
    ; even if this identity moved between the ring and a dive.
    DEC (HL)
    POP HL
    LD A,$FF              ; Palette D -> C. SCF leaves the DEC sign intact.
    SCF
    RET M
    LD B,$F8              ; Palette C -> native 4..7.
    CALL ARMOR_NATIVE
    SCF                   ; Absorbed hit: update the pose and play the ping.
    RET
    ASSERT $ == $3DE6
RANK_ALL:
    DB $34,$E8,$E8,$9E ; ALL in the four-byte gap after the armor return.
    ASSERT $ == $3DEA
ARMOR_KILL:
    POP HL
    LD A,$F0
    LD (HL),A
    OR A
    RET
ARMOR_ADDRESS:
    LD A,($9662)
    ADD A,C
    ADD A,C
    OR $80
    LD L,A
    LD H,$97
    RET
ARMOR_NEW:
    LD (IX+9),A
    PUSH HL
    PUSH BC
    LD C,A
    CP 36
    JR NC,ARMOR_NEW_DONE
    CALL ARMOR_ADDRESS
    LD (HL),0
ARMOR_NEW_DONE:
    LD A,C
    POP BC
    POP HL
    RET
ARMOR_LAND:
    LD (HL),$FF
    INC L
    PUSH HL
    CALL ARMOR_ROLL
    BIT 7,(HL)
    JR Z,ARMOR_COPIED
    ; LDIR at the caller copies this view to the ring this same tick.
    LD A,(IY+2)
    AND $F0
    ADD A,(HL)
    ADD A,$8C             ; 80/81 -> C/D without changing the high nibble.
    LD (IY+2),A
ARMOR_COPIED:
    POP HL
    RET
ARMOR_ROLL:
    ASSERT $ == $3E26 ; Called by the seed art hook in chip 3.
    CALL ARMOR_ADDRESS
    LD A,(HL)
    OR A
    RET NZ
    INC (HL)
    CALL $0DDB ; TUNING_STAGE, including player-local counter rollover.
    LD DE,ARMOR_ODDS-1
ARMOR_LOOP:
    INC DE
    SUB 24
    JR NC,ARMOR_LOOP
    LD A,(DE)
    OR A
    RET Z
    CP $FF
    JR Z,ARMOR_GREEN
    LD B,A
    CALL $1381
    CP B
    RET NC
ARMOR_GREEN:
    LD (HL),$81
    RET
; Only on actual pose refreshes. Retain bank, width and flip bits.
ARMOR_COLOR:
    LD B,A
    LD C,(IX+9)
    LD A,C
    CP 36
    JR NC,ARMOR_NATIVE
    CALL ARMOR_ADDRESS
    LD A,(HL)
    SUB $80
    JR C,ARMOR_NATIVE
    ADD A,8               ; Add 8 or 9 to the base palette 4.
    JR ARMOR_TINT
ARMOR_NATIVE:
    LD A,C
    RRCA
    RRCA
    AND $0F
    LD HL,$3201
    RST $18
    LD A,(HL)
ARMOR_TINT:
    ADD A,B
    RET
    ASSERT $ <= $3E69
    DEFS $3E69-$,0
; HL = matched radius, A = tint delta. Both halves share flip and bank.
ARMOR_ROUTED_TINT:
    INC L
    INC L
    ADD A,(HL)
    LD (HL),A
    INC L
    INC L
    INC L
    INC L
    LD (HL),A
    LD A,$F0
    SCF
    RET
    ASSERT $ <= $3E76
    DEFS $3E76-$,0
ARMOR_ODDS:
    INCLUDE "../progression/armor.asm"
    ASSERT $ == $3E81
