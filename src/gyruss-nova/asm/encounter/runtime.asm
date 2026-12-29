; Raw source-built Z80 DATA in the same Konami chip. Boot request5 places
; the first208 bytes in shared A720..A7EF, above native handshake/queues;
; request6 stages256 bytes for main work RAM9680..977F. No added memory.
    INCLUDE "../encounter/spread-policy.asm"
TUNE_FORMATION_TABLE EQU $0BA4
TUNE_FORMATION_COEF EQU $9E3F ; Last byte of the retired actor, above cone product.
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
    LD BC,256
    LDIR
    LD A,3
    CALL $23A0
    RET
; CAP_LOAD_PROFILE checks stage and entry state before reading the row.
TUNE_POLICY:
TUNE_NEW_STAGE:
    LD A,($9609)
    CALL $0DE8 ; Cache raw stage, select final tuning row after rollover.
    LD B,$FF
TUNE_DIVIDE:
    INC B
    SUB 24
    JR NC,TUNE_DIVIDE
    IF TUNE_SPLIT_AIM
    LD A,B
    RST $08
    LD (TUNE_FORMATION_COEF),A
    ENDIF
    LD A,B
    ADD A,A
    ADD A,A
    ADD A,B
    ADD A,A
    LD HL,$9F1A
    RST $08
    LD (TUNE_ROW),HL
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
TUNE_POLICY_READY:
    IF TUNE_SPLIT_AIM
    ; Keep the extra stage lookup inside the existing shared code page.
    LD HL,(TUNE_ROW)
    LD A,(HL)
    AND 15
    LD B,A
    LD A,(HL)
    RRCA
    RRCA
    RRCA
    RRCA
    AND 15
    LD ($9EAF),A
    INC HL
    LD A,($9601)
    OR A
    SET 7,A ; Keep the pending-count zero flag.
    LD (TUNE_VALID),A
    JR Z,TUNE_EFFECTIVE_CAP
    LD A,($9609)
    AND 3
    CP 2
    JR Z,TUNE_ENTRY_ONE
    JR NC,TUNE_EFFECTIVE_CAP
    RRA
    LD A,(HL)
    JR NC,TUNE_ENTRY_MASK
    RRCA
    RRCA
    RRCA
    RRCA
    JR TUNE_ENTRY_MASK
    ELSE
    LD HL,(TUNE_ROW)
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
    OR $80 ; 9601 is the pending count. Bit 7 distinguishes a valid cache.
    LD (TUNE_VALID),A
    CP $80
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
    ENDIF
TUNE_ENTRY_ONE:
    INC HL
    LD A,(HL)
    DEC HL
TUNE_ENTRY_MASK:
    AND 15
    CP B
    JR NC,TUNE_EFFECTIVE_CAP
    LD B,A
TUNE_EFFECTIVE_CAP:
    INC HL
    IF TUNE_SPLIT_AIM
    LD A,(HL)
    AND $C0
    LD C,A
    LD A,B
    ADD A,$88 ; Prefix map at 9F1A+110 on the same page as every row.
    LD L,A
    LD A,(HL)
    OR C
    LD H,A
    AND $CF
    LD L,A
    LD A,H
    RRCA
    RRCA
    RRCA
    RRCA
    AND 3
    LD H,A
    LD ($9EAD),HL
    ELSE
    LD C,(HL)
    LD A,B
    LD HL,$9F1A+110
    RST $08
    LD D,A ; Prefix map: native low nibble, private high two bits.
    LD A,C
    AND $C0 ; Bit6 chance spacing; bit7 random-formation engine policy.
    OR D
    AND $CF ; Native prefix plus spacing/random policy; private bits stay separate.
    LD ($9EAD),A
    LD A,D
    RRCA
    RRCA
    RRCA
    RRCA
    AND 3
    LD ($9EAE),A
    ENDIF
    RET
; A is native current/lead aim; B is the native firing half-cone.
TUNE_AIM:
    IF TUNE_SPLIT_AIM
    PUSH BC
    LD E,(HL)
    LD A,E
    INC A
    LD A,B
    JR NZ,TUNE_AIM_PRODUCT
    SUB 1
    ADC A,0
    LD H,A
    JR TUNE_AIM_RANGE
TUNE_AIM_PRODUCT:
    ELSE
    LD C,A
    LD A,(TUNE_SPREAD_COEF)
    LD E,A
    AND A
    LD A,C
    RET Z
    PUSH BC
    LD A,B
    ENDIF
    CALL $3D79 ; Cache the maximum, never the randomized target.
TUNE_AIM_RANGE:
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
TUNE_SPEED_SELECTED:
    AND A
    JR Z,TUNE_FIXED_SPEED
    LD C,A
    LD A,E
    LD E,C
    CALL $3D99 ; Cached ceiling, keyed by native low byte and coefficient.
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
; Sweep eight phases between the endpoints. At 250% the largest half-width
; is 51. Only the final ADD can overflow: the prior product is <= 5*51.
; SLA E clears carry for phases 0 and 1. INC B, JR and DJNZ preserve it.
TUNE_BEAM_SWEEP:
    LD A,($9400)
    AND 7
    ; Phase is 0..7. Start at either zero or one width and add
    ; two widths at a time. At most three additions on the hot path.
    RRA ; AND 7 cleared carry.
    LD B,A
    LD A,(TUNE_HALF)
    LD C,A
    SBC A,A
    AND C
    LD E,C
    SLA E
    INC B
    JR TUNE_SWEEP_TEST
TUNE_SWEEP_ADD:
    ADD A,E
TUNE_SWEEP_TEST:
    DJNZ TUNE_SWEEP_ADD
    RR A ; Divide the nine-bit product (carry:A, at most 357) by two.
    SRL A
    SUB C
    LD B,A
    LD A,($932E)
    ADD A,B
    LD (IY+3),A
    RET
    ASSERT $ <= $9719
    DEFS $9719-$,0
    ASSERT $ == $9719
; Draw one planet per preview, without replacement until death or stage change.
; HL is the native pointer, A the catalog ID, D the ordered stage index.
; Return D unchanged for ordered groups or the pointer page for random
; groups. The queue keeps the ID and pointer until actual release.
TUNE_PICK_FORMATION:
    LD ($9B2F),A
    LD A,($9EAD)
    RLCA
    RET NC
    LD A,6
    CALL $3739 ; DRAW_PLANET
    LD B,A
    LD A,($91AE)
    OR A
    LD A,B
    JR Z,TUNE_PICK_REGULAR
    ADD A,24 ; All four bonus records per planet are eligible.
    JR TUNE_PICK_SELECTED
TUNE_PICK_REGULAR:
    ; Two choices per planet, except Neptune and Uranus have only one.
    ; Center on Saturn so only the two negative pairs need folding.
    SRL A ; 0..11
    SUB 4
    JR NC,TUNE_PICK_INDEX
    SRA A ; -4,-3,-2,-1 become -2,-2,-1,-1
TUNE_PICK_INDEX:
    ADD A,2 ; 0,0,1,1,2,3,4,5,6,7,8,9 in the regular catalog
    LD HL,$1602
    RST $08
    ASSERT $ <= $9740
    DEFS $9740-$,0
    ASSERT $ == $9740
TUNE_PICK_SELECTED:
    LD ($9B2F),A
    LD E,A
    AND 3
    LD B,A
    LD A,E
    AND $FC
    CP 24
    JR C,TUNE_PICK_REGULAR_ROW
    SUB 22
    JR TUNE_PICK_POINTER
TUNE_PICK_REGULAR_ROW:
    SUB 1
    JR NC,TUNE_PICK_POINTER
    LD A,23
TUNE_PICK_POINTER:
    ADD A,A
    ADD A,A
    ADD A,B
    LD HL,$5152
    RST $10
    EX DE,HL
    RET
; +04 is valid only for incoming route states. Native4001 reuses it during
; settling;4F16 must select the wave vector for states4..6.
TUNE_ACTOR_VECTOR:
    LD A,($9B2F)
    CALL $14D6
    JP $03F2
; Called with HL already restored to the queued count byte.
TUNE_RELEASE_BATCH:
    XOR A
    LD ($9B02),A
    LD A,($9EAD)
    RLCA
    LD A,(HL)
    CALL C,$160C
TUNE_RELEASE_COUNT:
    JP $0464 ; Native kill count plus a separate unappeared-member count.
    NOP
; New-game path skips helpers in the retired inline padding5F76..5F7E.
TUNE_NEW_GAME:
    CALL $14C4
    JP $5F7F
    ASSERT $ <= $9780
    DEFS $9780-$,0
    ENT
    ASSERT $ == $FF54
