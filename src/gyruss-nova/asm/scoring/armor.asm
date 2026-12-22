; Two bytes per ordinary identity just above the encounter payload.
; 9780..97C7, alternating P1/P2. No slot scan, no writes to saved ring
; records, no dependency on which moving slot launches the next dive.
; 00 incoming, 01 rolled/spent, FF armored. Only new actors reset a byte.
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
    LD (HL),1
    POP HL
    ; Return native palette minus green. Apply the delta immediately
    ; to the existing pose, without changing the actor's phase or timer.
    LD B,$F7              ; -9, plus the native palette offset 0..3.
    CALL ARMOR_NATIVE
    SCF                   ; Carry suppresses the corresponding score packet.
    RET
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
ARMOR_SEED:
    LD A,C
    CALL ARMOR_NEW
    CALL ARMOR_ROLL
    JP SURV_COORDS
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
    OR 13
    LD (IY+2),A
ARMOR_COPIED:
    POP HL
    RET
ARMOR_ROLL:
    CALL ARMOR_ADDRESS
    LD A,(HL)
    OR A
    RET NZ
    INC (HL)
    LD A,($9609)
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
    LD (HL),$FF
    RET
; Only on actual pose refreshes. Retain bank, width and flip bits.
ARMOR_COLOR:
    LD B,A
    LD C,(IX+9)
    LD A,C
    CP 36
    JR NC,ARMOR_NATIVE
    CALL ARMOR_ADDRESS
    BIT 7,(HL)
    LD A,9
    JR NZ,ARMOR_TINT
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
