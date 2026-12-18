; Raw Z80 instructions in the existing Konami ROM, fetched as DATA by that CPU.
; The two board CPUs load this third page to existing shared staging A600..A6FF.
    ASSERT $ == $FC00
    DISP $A600
    ASSERT $ == PROG_VECTOR_LOOKUP
; Expand native positive samples, placing all four symmetric positions.
; IX advances16 bytes; HL advances64 bytes. Never scale the word values:
; multiplying displacement with an unchanged route clock expands its geometry.
    LD C,L
PROG_VECTOR_SAMPLE:
    LD E,(IX+0)
    LD D,(IX+1)
    INC IX
    INC IX
PROG_VECTOR_SCALED:
    LD L,C
    LD (HL),E
    INC L
    LD (HL),D
    LD A,C
    NEG
    XOR C
    AND 63
    XOR C
    LD L,A
    LD (HL),E
    INC L
    LD (HL),D
    XOR A
    SUB E
    LD E,A
    SBC A,A
    SUB D
    LD D,A
    LD A,L
    DEC A ; Inline word store leaves L one byte past its starting position.
    XOR 32
    LD L,A
    LD (HL),E
    INC L
    LD (HL),D
    LD A,C
    XOR 32
    LD L,A
    LD (HL),E
    INC L
    LD (HL),D
    INC C
    INC C
    LD A,C
    AND 15
    JR NZ,PROG_VECTOR_SAMPLE
    LD L,C
    LD DE,0
    LD (HL),E
    INC L
    LD (HL),D
    LD A,C
    XOR 32
    LD L,A
    LD (HL),E
    INC L
    LD (HL),D
    LD A,C
    ADD A,48
    LD L,A
    RET NC
    INC H
    RET
    ASSERT $ <= SPEED_FIRE
    DEFS SPEED_FIRE-$,0
    ASSERT $ == SPEED_FIRE
    LD A,(SPEED_EXTRA)
    AND A
    RET NZ ; One shot opportunity per real frame, on the final motion tick.
    LD A,(SPEED_REAL)
    JP $2BB6
    ASSERT $ <= SPEED_RESTORE
    DEFS SPEED_RESTORE-$,0
    ASSERT $ == SPEED_RESTORE
    LD A,(SPEED_REAL)
    LD ($9400),A
    RET
    ASSERT $ <= PROG_FIRE_GATE
    DEFS PROG_FIRE_GATE-$,0
; Constant-time lookup: a zero bit opens the existing extra firing phase.
; B (actual frame) is preserved; C/HL are scratch at the firing caller.
    LD A,($9B2D)
    RRCA
    RRCA
    RRCA
    RRCA
    AND 3
    LD HL,PROG_FIRE_MASKS
    RST $08
    LD C,A
    LD A,B
    RRCA
    RRCA
    RRCA
    RRCA
    AND 7
    LD HL,PROG_FIRE_BITS
    RST $08
    AND C
    RET
PROG_FIRE_MASKS:
    DB $EE,$EC,$CC,$C8 ; Inverse masks:10/11/12/13 opportunities per128.
    ASSERT $ <= PROG_BONUS_EXTRA
    DEFS PROG_BONUS_EXTRA-$,0
; Add a sixteenth-frame rate, then publish this frame's native tick range.
; At100% use the real native phase exactly. Faster clocks advance every AI
; turn, route timer and pending-entry delay alongside unscaled displacement.
    ASSERT $ == SPEED_CLOCK
    LD C,A
    ADD A,(HL)
    LD B,A
    AND 15
    LD (HL),A
    LD A,B
    RRCA
    RRCA
    RRCA
    RRCA
    AND 3
    INC HL
    LD (HL),A ; Tick count1..3.
    INC HL
    LD B,(HL)
    PUSH AF
    LD A,C
    CP 16
    JR NZ,SPEED_CLOCK_PREVIOUS
    LD A,($9400)
    DEC A
    LD B,A
SPEED_CLOCK_PREVIOUS:
    POP AF
    ADD A,B
    LD (HL),A ; Virtual last frame.
    INC HL
    LD (HL),B ; Virtual frame immediately before the first tick.
    RET
SPEED_STATE_TABLE:
    DB $43,$43,$47,$47,$43,$47,$43,$47,$47,$47,$47,$47,$47
    ASSERT $ <= PROG_STAGE_PREP
    DEFS PROG_STAGE_PREP-$,0
; Stage parameters refresh policy only. All eight native vectors were expanded
; once at boot and stay immutable;4ECB selects the native autonomous index.
; Retain the caller's selected parameter DE and actor IX.
    PUSH DE
    CALL CAP_LOAD_PROFILE ; Also refresh spacing/caps for direct chance selection.
    POP DE
    LD A,D
    INC A
    RET NZ ; All native parameter records have D below60.
    POP AF ; Early READY caller skips4194's parameter-copy continuation.
    RET
    ASSERT $ <= SPEED_ACTOR
    DEFS SPEED_ACTOR-$,0
    ASSERT $ == SPEED_ACTOR
    LD HL,SPEED_ENTRY_TICKS
    LD A,($91AE)
    AND A
    JR NZ,SPEED_ACTOR_SELECTED
    LD A,(IX+10)
    LD HL,SPEED_STATE_TABLE
    RST $08
    LD L,A
    LD H,$9E
SPEED_ACTOR_SELECTED:
    LD B,(HL)
    INC HL
    INC HL
    LD C,(HL)
    INC C
SPEED_ACTOR_LOOP:
    LD A,B
    SRL A ; Boolean: counts2/3 are intermediate; count1 is the final tick.
    LD (SPEED_EXTRA),A
    LD A,C
    LD ($9400),A
    PUSH BC
    LD A,(IX+0)
    INC A
    JR Z,SPEED_ACTOR_FF
    INC A
    JR NZ,SPEED_ACTOR_DONE_POP
    CALL $252A ; Native FE startup/entry wait dispatch, without recounting.
    JR SPEED_ACTOR_NEXT
SPEED_ACTOR_FF:
    LD A,(IX+10)
    CALL $2540 ; Native state table dispatch, without recounting.
SPEED_ACTOR_NEXT:
    POP BC
    INC C
    DJNZ SPEED_ACTOR_LOOP
    JR SPEED_ACTOR_DONE
SPEED_ACTOR_DONE_POP:
    POP BC
SPEED_ACTOR_DONE:
    XOR A
    LD (SPEED_EXTRA),A
    JP SPEED_RESTORE
    ASSERT $ <= $A700
    DEFS $A700-$,0
    ENT
    ASSERT $ == $FD00
