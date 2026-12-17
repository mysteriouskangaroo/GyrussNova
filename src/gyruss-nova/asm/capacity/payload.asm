; Z80 instructions stored as DATA in the existing Konami ROM, copied by the
; board's two real CPUs at cold start. DISP gives their actual execution PCs.
    ASSERT $ == $F800
    DISP $9A00
    ASSERT $ == CAP_SCHEDULE
    XOR A
    LD (CAP_REQUEST+1),A
    LD A,($902E)
    PUSH AF
    CALL $324B
    POP AF
    AND A
    RET Z ; Never initialize another attacker with a fresh entry cohort.
    LD A,($91AE)
    AND A
    RET NZ
    LD A,($9000)
    INC A
    RET NZ
    LD A,($9601)
    AND A
    RET Z ; Existing post-entry attack/orb rules remain authoritative.
    LD HL,$9E00
    LD DE,$9E80
CAP_ADMISSION_LIMIT:
    LD B,3 ; Three active extras; retired two records remain reserved.
CAP_FIND_EXTRA:
    LD A,(HL)
    AND A
    JR Z,CAP_FOUND_EXTRA
    LD A,L
    ADD A,16
    LD L,A
    LD A,E
    ADD A,8
    LD E,A
    DJNZ CAP_FIND_EXTRA
    RET
CAP_FOUND_EXTRA:
    PUSH HL
    POP IX
    LD A,B
    ADD A,10
    LD (IX+15),A ; Native phases11..13, distinct from original ten slots.
    LD (CAP_REQUEST),HL
    LD (CAP_REQUEST_VIEW),DE
    LD A,1
    LD ($921E),A
    CALL $3280 ; One bounded native candidate-group search, valid IDs0..35.
    XOR A
    LD (CAP_REQUEST+1),A
    RET
    DEFS CAP_SELECT-$,0
    LD A,(CAP_REQUEST+1)
    AND A
    JR Z,CAP_SELECT_NATIVE
    LD HL,(CAP_REQUEST)
    LD DE,16
    EXX
    LD HL,(CAP_REQUEST_VIEW)
    LD DE,8
    LD B,1
    JP $32E2 ; Native transfer, including original identity and output clearing.
CAP_SELECT_NATIVE:
    LD HL,$9010
    JP $32B6
    DEFS CAP_BODY-$,0
    LD A,($91AE)
    AND A
    RET NZ
    CALL $5948
    LD A,($9000)
    INC A
    RET NZ
    LD IX,$9E00
    LD IY,$9E80
    LD B,3
    JP $595A
    DEFS CAP_HIT_SINGLE-$,0
    CALL $5B79
    RET NZ
    LD HL,$9E00
    LD B,3
    LD IY,$9E80
    JP $5B79
    ASSERT $ == CAP_HIT_PAIR
    CALL $5BC3
    RET NZ
    LD HL,$9E00
    LD B,3
    LD IY,$9E80
    JP $5BC3
    ASSERT $ == CAP_COPY
    LDI ; Last native strided suffix byte, redirected at04E7.
    LD E,$80 ; D is already A1/A3: selected shared bank +0180.
    LD HL,$9E50
    LD BC,40 ; Ten4-byte bullets; skip retired two-bullet gap.
    LDIR
    LD E,$B0 ; Preserve shared paired-mover base01B0.
    LD HL,$9E80
    LD C,24 ; B=0 after LDIR: three8-byte movers only.
    LDIR
    RET
    DEFS CAP_COHORT-$,0
    LD A,IXH
    CP $9E
    JP NZ,$5092
    OR 1 ; A private attacker never completes the entering cohort.
    RET
    DEFS $9B00-$,0
    ENT
    ASSERT $ == $F900
    DISP $9B68
    ASSERT $ == CAP_CLEAN
    ; Cleanup also retires old15/12 storage on resets and turns.
    XOR A
    LD HL,$9E00
    LD DE,16
    LD B,5
CAP_CLEAN_MOVERS:
    LD (HL),A
    ADD HL,DE
    DJNZ CAP_CLEAN_MOVERS
    LD HL,$9E50
    LD E,4
    LD B,22
CAP_CLEAN_VIEWS:
    LD (HL),A
    ADD HL,DE
    DJNZ CAP_CLEAN_VIEWS
    LD HL,$93B0
    LD E,16
    LD B,4
CAP_CLEAN_BULLETS:
    LD (HL),A
    ADD HL,DE
    DJNZ CAP_CLEAN_BULLETS
    LD (CAP_REQUEST+1),A
    LD HL,$9010
    RET
    DEFS CAP_WAIT-$,0
    LD HL,$9010
    LD B,10
    CALL CAP_WAIT_RANGE
    RET NZ
    LD HL,$9E00
    LD B,3
CAP_WAIT_RANGE:
    LD DE,16
CAP_WAIT_LOOP:
    LD A,(HL)
    AND A
    RET NZ
    ADD HL,DE
    DJNZ CAP_WAIT_LOOP
    RET
    DEFS CAP_CAPTURE-$,0
    LD A,(IX+9)
    CP 36
    RET NC ; Special IDs28h/2Ch must never alias shots in the saved hazard table.
    JP $24FC
    DEFS CAP_BULLET_LIMIT-$,0
    LD A,($908E)
    AND A
    RET Z
    LD B,A
    INC A
    SRL A
    ADD A,B ; Preserve existing ceil(native stage allowance * 1.5).
    CP 11
    JR C,CAP_STAGE_LIMIT_READY
    LD A,10 ; Hard pool cap; lower-stage allowances remain unchanged.
CAP_STAGE_LIMIT_READY:
    LD B,A
    LD A,($9605)
    CPL
    LD E,A
    ADD A,A
    ADD A,E
    ADD A,114 ; 3*(37-population), for the native0..36 population range.
    CP B
    RET C
    LD A,B
    RET
    DEFS $9C00-$,0
    ENT
    ASSERT $ == $F998
    DISP $9EB0
    INCLUDE "../capacity/stars.asm"
    DEFS $9F18-$,0
    ENT
    ASSERT $ == $FA00
