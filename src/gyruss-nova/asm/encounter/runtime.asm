; Raw source-built Z80 DATA in the same Konami chip. Boot request5 places
; the first208 bytes in shared A720..A7EF, above native handshake/queues;
; request6 stages154 bytes for main work RAM9680..9719. No added memory.
TUNE_VALID EQU $9E30
TUNE_STAGE EQU $9E31
TUNE_ROW EQU $9E32
TUNE_HALF EQU $9E34
TUNE_SPEED_COEF EQU $9E35
TUNE_SPREAD_COEF EQU $9E36
TUNE_AST_MIN EQU $9E37
TUNE_AST_MAX EQU $9E38
TUNE_BEAM_MIN EQU $9E39
TUNE_BEAM_MAX EQU $9E3A
TUNE_WIDTH_EXTRA EQU $9E3B
TUNE_MUL EQU $2C82
TUNE_END_PLUS EQU $9A76
TUNE_END_MINUS EQU $9AF3
TUNE_AST_LAUNCH EQU $2C93
    ORG $FD84
    DISP $A720
TUNE_BOOT:
    LD A,6
    CALL $23A0
    LD DE,$9680
    LD BC,154
    LDIR
    LD A,3
    CALL $23A0
    RET
; HL points to this loop's ten-byte row. Save stage parameters/IX at callers.
TUNE_POLICY:
    LD (TUNE_ROW),HL
    LD A,($9609)
    LD B,A
    LD A,(TUNE_STAGE)
    CP B
    JR NZ,TUNE_NEW_STAGE
    LD A,(TUNE_VALID)
    AND A
    JR NZ,TUNE_POLICY_READY
TUNE_NEW_STAGE:
    LD A,B
    LD (TUNE_STAGE),A
    LD A,1
    LD (TUNE_VALID),A
    PUSH HL
    INC HL
    INC HL
    INC HL
    LD DE,TUNE_SPEED_COEF
    LD BC,7
    LDIR
    LD A,16
    LD (TUNE_HALF),A
    CALL TUNE_AST_ROLL
    CALL TUNE_BEAM_ROLL
    POP HL
TUNE_POLICY_READY:
    LD A,(HL)
    LD B,A
    RRCA
    RRCA
    RRCA
    RRCA
    AND 15
    LD ($9EAF),A
    LD A,B
    AND 15
    LD B,A ; Overall center cap.
    INC HL
    LD A,($9601)
    AND A
    JR Z,TUNE_EFFECTIVE_CAP
    LD A,($9609)
    AND 3
    CP 3
    JR Z,TUNE_EFFECTIVE_CAP ; Chance retains its settled cache, never attacks.
    DEC A
    JR Z,TUNE_ENTRY_TWO
    DEC A
    JR Z,TUNE_ENTRY_ONE
    LD A,(HL)
    JR TUNE_ENTRY_MASK
TUNE_ENTRY_TWO:
    LD A,(HL)
    RRCA
    RRCA
    RRCA
    RRCA
    JR TUNE_ENTRY_MASK
TUNE_ENTRY_ONE:
    INC HL
    LD A,(HL)
TUNE_ENTRY_MASK:
    AND 15
    CP B
    JR NC,TUNE_EFFECTIVE_CAP
    LD B,A
TUNE_EFFECTIVE_CAP:
    LD A,B
    LD HL,$9F1A+110
    RST $08
    LD D,A ; Prefix map: native low nibble, private high two bits.
    LD HL,(TUNE_ROW)
    INC HL
    INC HL
    LD A,(HL)
    AND $40
    OR D
    AND $4F ; Private-prefix bits are not part of the native cache contract.
    LD ($9EAD),A
    LD A,D
    RRCA
    RRCA
    RRCA
    RRCA
    AND 3
    LD ($9EAE),A
    RET
; A is native current/lead aim; B is the native firing half-cone.
TUNE_AIM:
    LD C,A
    LD A,(TUNE_SPREAD_COEF)
    AND A
    LD A,C
    RET Z
    PUSH BC
    LD A,(TUNE_SPREAD_COEF)
    LD E,A
    LD A,B
    CALL TUNE_MUL
    LD C,H ; Maximum extra offset, always below the native cone.
    LD A,H
    ADD A,A
    INC A
    LD E,A
    CALL TUNE_RANDOM
    LD A,H
    SUB C
    POP BC
    ADD A,C
    RET
TUNE_BEAM_END:
    LD A,(TUNE_BEAM_MIN)
    AND A
    RET NZ
    LD A,($92EE)
    LD ($92CE),A
    RET
TUNE_RANDOM:
    LD A,R
    ADD A,A ; R has seven changing bits; use both halves of the range.
    OR 1
    XOR B
    JP TUNE_MUL
    ASSERT $ <= $A7F0
    DEFS $A7F0-$,0
    ENT
    ASSERT $ == $FE54
    DISP $9680
; B retains enemy angle, DE native signed velocity. Update the actual radial
; velocity fields. Refresh sampling has fixed work and no rejection loop.
TUNE_SHOT_SPEED:
    PUSH DE
    LD A,(TUNE_SPEED_COEF)
    AND A
    JR Z,TUNE_FIXED_SPEED
    LD C,A
    LD A,E
    LD E,C
    CALL TUNE_MUL ; floor(native low byte * coefficient /256).
    LD A,L
    AND A
    JR Z,TUNE_SPEED_CEIL
    INC H
TUNE_SPEED_CEIL:
    LD A,C
    ADD A,A
    SUB H ; (512-native low)*coefficient/256, rounded down.
    JR NZ,TUNE_SPEED_RANGE
    DEC A ;256 at native512/150% becomes255, not a zero-speed interval.
TUNE_SPEED_RANGE:
    INC A
    LD E,A ; Zero represents the full256-value interval.
    LD A,R
    ADD A,A
    OR 1
    XOR B
    INC E
    DEC E
    JR Z,TUNE_SPEED_SAMPLED
    CALL TUNE_MUL
    LD A,H
    JR TUNE_SPEED_SAMPLED
TUNE_FIXED_SPEED:
    XOR A
TUNE_SPEED_SAMPLED:
    POP DE
    LD C,A
    LD A,E
    SUB C
    LD (IX+8),A
    LD A,D
    SBC A,0
    LD (IX+7),A
    RET
TUNE_AST_ROLL:
    LD DE,(TUNE_AST_MIN)
    LD HL,$906E
    JR TUNE_ROLL
TUNE_BEAM_ROLL:
    LD DE,(TUNE_BEAM_MIN)
    LD HL,$92CE
TUNE_ROLL:
    LD A,E
    AND A
    RET Z ; Null/null retains the native timer and reload path.
    PUSH HL
    LD C,E
    LD A,D
    SUB E
    INC A
    LD E,A
    CALL TUNE_RANDOM
    LD A,H
    ADD A,C
    POP HL
    LD (HL),A
    RET
TUNE_AST_END:
    LD A,(TUNE_AST_MIN)
    AND A
    RET NZ ; Configured cooldown already counts from appearance.
    LD A,($901E)
    JP $45FD ; Original native reload arithmetic after displaced load.
TUNE_BEAM_START:
    CALL TUNE_BEAM_ROLL
    LD A,(TUNE_WIDTH_EXTRA)
    INC A
    LD E,A
    CALL TUNE_RANDOM
    LD A,H
    ADD A,16
    LD (TUNE_HALF),A
    LD A,($9400) ; Replay displaced native angular-center selector.
    RET
; Sweep the same eight phases between the actual endpoint angles. Maximum
; half-width35 keeps phase*half <=245, before the native /4 reduction.
TUNE_BEAM_SWEEP:
    LD A,($9400)
    AND 7
    LD B,A
    LD A,(TUNE_HALF)
    LD C,A
    XOR A
    INC B
    JR TUNE_SWEEP_TEST
TUNE_SWEEP_ADD:
    ADD A,C
TUNE_SWEEP_TEST:
    DJNZ TUNE_SWEEP_ADD
    SRL A
    SRL A
    SUB C
    LD B,A
    LD A,($932E)
    ADD A,B
    LD (IY+3),A
    RET
    ASSERT $ <= $971A
    DEFS $971A-$,0
    ENT
    ASSERT $ == $FEEE
