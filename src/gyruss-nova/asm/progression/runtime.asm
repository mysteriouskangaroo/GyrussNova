; Raw Z80 instructions in the existing Konami ROM, fetched as DATA by that CPU.
; The two board CPUs load this third page to existing shared staging A600..A6FF.
    ASSERT $ == $FC00
    DISP $A600
    ASSERT $ == PROG_VECTOR_LOOKUP
 ; Expand each of eight positive samples once, placing all four symmetric
; positions directly. IX advances16 bytes; HL advances64 bytes. B is scale.
    LD C,L
PROG_VECTOR_SAMPLE:
    LD E,(IX+0)
    LD D,(IX+1)
    INC IX
    INC IX
    LD A,B
    AND A
    JR Z,PROG_VECTOR_SCALED
    PUSH HL
    LD H,D
    LD L,E
    SRL H
    RR L
    DEC A
    JR NZ,PROG_VECTOR_SUM
    SRL H
    RR L
PROG_VECTOR_SUM:
    ADD HL,DE
    EX DE,HL
    POP HL
PROG_VECTOR_SCALED:
    LD L,C
    CALL PROG_STORE_WORD
    LD A,C
    NEG
    XOR C
    AND 63
    XOR C
    LD L,A
    CALL PROG_STORE_WORD
    XOR A
    SUB E
    LD E,A
    SBC A,A
    SUB D
    LD D,A
    LD A,L
    DEC A ; STORE_WORD leaves L one byte past its starting position.
    XOR 32
    LD L,A
    CALL PROG_STORE_WORD
    LD A,C
    XOR 32
    LD L,A
    CALL PROG_STORE_WORD
    INC C
    INC C
    LD A,C
    AND 15
    JR NZ,PROG_VECTOR_SAMPLE
    LD L,C
    LD DE,0
    CALL PROG_STORE_WORD
    LD A,C
    XOR 32
    LD L,A
    CALL PROG_STORE_WORD
    LD A,C
    ADD A,48
    LD L,A
    RET NC
    INC H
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
; A is actual or virtual frame phase. The same predicate serves live routes
; and warnings. Preserve BC/DE when no extra tick is requested.
    PUSH BC
    AND 3
    LD C,A
    LD A,($9B2D)
    RLCA
    RLCA
    AND 3
    JR Z,PROG_NO_EXTRA
    CP 2
    JR Z,PROG_HALF_EXTRA
    DEC A
    LD A,C
    JR Z,PROG_QUARTER_EXTRA
    CP 3 ;175%: all phases except3.
    JR Z,PROG_NO_EXTRA
    JR PROG_DO_EXTRA
PROG_HALF_EXTRA:
    LD A,C
    AND 1 ;150%: even phases.
    JR NZ,PROG_NO_EXTRA
    JR PROG_DO_EXTRA
PROG_QUARTER_EXTRA:
    AND A ;125%: phase0 only.
    JR NZ,PROG_NO_EXTRA
PROG_DO_EXTRA:
    POP BC
    JP $0BC5 ; Existing route-clock update plus native movement/render setup.
PROG_NO_EXTRA:
    POP BC
    RET
    ASSERT $ <= PROG_STAGE_PREP
    DEFS PROG_STAGE_PREP-$,0
; Native parameter loading owns this non-combat preparation point. Rebuild
; all vectors only when a speed mode changes; only the autonomous vector when
; its native index changes. Identical refresh/resume calls do no vector work.
; Retain the caller's selected parameter DE and actor IX.
    PUSH DE
    PUSH IX
    LD A,($9B2D)
    AND 15
    LD HL,PROG_ENTRY_CACHE
    CP (HL)
    JR NZ,PROG_ALL_VECTORS
    INC HL
    LD A,($960A)
    CP (HL)
    JR Z,PROG_PREP_DONE
    LD (HL),A
    LD IX,$5042
    LD HL,$9DC0
    LD B,1
    CALL $4F79
    JR PROG_PREP_DONE
PROG_ALL_VECTORS:
    LD (HL),A
    INC HL
    LD A,($960A)
    LD (HL),A
    CALL $4F70
PROG_PREP_DONE:
    CALL CAP_LOAD_PROFILE ; Also refresh spacing/caps for direct chance selection.
    POP IX
    POP DE
    LD A,D
    INC A
    RET NZ ; All native parameter records have D below60.
    POP AF ; Early READY caller skips4194's parameter-copy continuation.
    RET
    ASSERT $ <= PROG_INIT
    DEFS PROG_INIT-$,0
; Boot wrapper set native index0; cache both the speed nibble and that index.
    LD HL,0
    LD (PROG_ENTRY_CACHE),HL
    XOR A
    LD ($9B2D),A
    CALL $4F70 ; Bootstrap is now resident; prepare before enabling gameplay.
    JP CAP_LOAD_PROFILE
    ASSERT $ <= $A700
    DEFS $A700-$,0
    ENT
    ASSERT $ == $FD00
