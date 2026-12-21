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
    ; Fetch both bytes at once. Only the final tick can enter the
    ; real-frame schedule, regardless of the current virtual art phase.
    ASSERT SPEED_EXTRA == SPEED_REAL+1
    LD HL,(SPEED_REAL)
    LD A,H
    AND A
    RET NZ
    LD A,L
    JP $2BB6
    ASSERT $ <= SPEED_RESTORE
    DEFS SPEED_RESTORE-$,0
    ASSERT $ == SPEED_RESTORE
    LD A,(SPEED_REAL)
    LD ($9400),A
    RET
    ASSERT $ <= PROG_FIRE_GATE
    DEFS PROG_FIRE_GATE-$,0
    ASSERT $ == PROG_FIRE_GATE
; Only the optional phase reaches this point. Blocks 0 and 4 allow
; it at every rate. Otherwise index the minimum rate by frame bits
; 4..6. The profile already stores the rate in bits 4..5.
    LD A,B
    AND $30
    RET Z
    LD A,B
    RRCA
    RRCA
    RRCA
    RRCA
    AND 7
    OR LOW FIRE_MIN_RATE
    LD L,A
    LD H,HIGH FIRE_MIN_RATE
    LD A,($9B2D)
    AND $30
    CP (HL)
    SBC A,A ; A=0 and Z set if this profile admits the extra phase.
    RET
    ASSERT $ == $A678
FIRE_MIN_RATE:
    INCLUDE "../progression/fire-rates.asm"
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
    INC HL ; Next clock, if any. D preserves the packed profile.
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
    INCLUDE "../progression/actor-policy.asm"
    ASSERT $ <= $A700
    DEFS $A700-$,0
    ENT
    ASSERT $ == $FD00
