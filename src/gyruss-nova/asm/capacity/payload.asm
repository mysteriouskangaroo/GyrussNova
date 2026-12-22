; Z80 instructions stored as DATA in the existing Konami ROM, copied by the
; board's two real CPUs at cold start. DISP gives their actual execution PCs.
    ASSERT $ == $F800
    DISP $9A00
    ASSERT $ == CAP_SCHEDULE
    CALL CAP_LOAD_PROFILE ; Native total-board index, including either player's loop.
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
    LD A,(CAP_EXTRA_MAX)
    AND A
    RET Z ; Zero is valid; never enter DJNZ with B=0.
    LD B,A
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
    ; Cached native/private prefixes already include the current numeric
    ; entry cap. There is no separate permission bit or per-actor counter.
    LD A,(CAP_REQUEST+1)
    AND A
    JR Z,CAP_SELECT_NATIVE
    LD HL,(CAP_REQUEST)
    LD DE,16
    EXX
    LD HL,(CAP_REQUEST_VIEW)
    LD DE,8
    LD B,1
    JP CAP_NATIVE_SCAN ; Private allocation is already bounded by CAP_EXTRA_MAX.
CAP_SELECT_NATIVE:
    LD HL,$9010
    JP $32B6
    ASSERT $ == CAP_PROFILE_COPY
    LD B,A
    LD A,($9E34)
    ADD A,B
    LD (IY+3),A
    RET
    DEFS CAP_BODY-$,0
    LD A,($91AE)
    AND A
    RET NZ
    ; Zero private attackers use JP instead of CALL for both collision
    ; routines. Return directly after the native scan, never DJNZ from zero.
    DB CAP_RANGE_CALL
    DW $5948
    LD A,($9000)
    INC A
    RET NZ
    LD IX,$9E00
    LD IY,$9E80
    LD B,CAP_PRIVATE_COUNT ; Third physical record belongs to the invulnerable asteroid.
    JP $595A
    DEFS CAP_HIT_SINGLE-$,0
    DB CAP_RANGE_CALL
    DW $5BC3 ; Player-only swept radial test; ship/enemy shots retain5B79.
    RET NZ
    LD HL,$9E00
    LD B,CAP_PRIVATE_COUNT ; Third physical record belongs to the invulnerable asteroid.
    JP $5B68 ; Set the angle pointer for private routed targets.
    DEFS CAP_WARNING_RAPID-$,0
    ASSERT $ == CAP_WARNING_RAPID
    LD A,($9B0E)
    CP 3
    CCF
    RET NC ; States0 idle,1 computing,2 already published,3 ready.
    LD A,($9E98)
    CP 2 ; Publish at the penultimate actual appearance, or immediately if cleared.
    RET ; Preserves HL/IX/IY/BC/DE; no actor or hazard writes.
    DEFS CAP_COPY-$,0
    ASSERT $ == CAP_COPY
    LDI ; Last native strided suffix byte, redirected at04E7.
    LD E,$80 ; D is already A1/A3: selected shared bank +0180.
    LD HL,$9E50
    LD BC,4*CAP_BULLET_COUNT ; Skip every unused shot view.
    CALL $20F1+2*((16-4*CAP_BULLET_COUNT) & 15) ; Partial block first.
    LD E,$B0 ; Preserve shared paired-mover base01B0.
    LD L,$80 ; H remains 9E for every configured shot count.
    LD C,24 ; B=0 after the shot copy. Three 8-byte movers only.
    JP $2101 ; 8 bytes, then one full 16-byte block.
    ASSERT $ == CAP_COHORT
    LD A,IXH
    CP $9E
    JP NZ,$5092
    OR 1 ; A private attacker never completes the entering cohort.
    RET
    ASSERT $ == CAP_LOAD_PROFILE
; The workbook row only changes with the stage. A change in the pending
; formation count only affects admission. Zero valid byte forces a cold load.
    LD HL,(TUNE_VALID)
    LD A,($9609)
    CP H
    JR NZ,CAP_RELOAD_STAGE
    LD A,($9601)
    OR $80
    CP L
    RET Z
    LD A,L
    AND A
    JP NZ,TUNE_POLICY_READY
CAP_RELOAD_STAGE:
    JP TUNE_NEW_STAGE
    DEFS $9AF3-$,0
    LD B,A
    LD A,($9E34)
    NEG
    ADD A,B
    LD (IY+3),A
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
    ; HL already equals9E50 after clearing five retired/current actor starts.
    LD E,4
    LD B,22
CAP_CLEAN_VIEWS:
    ASSERT $ == CAP_SHOT_CLEAN_TAIL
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
    LD B,A
    LD A,(CAP_SHOT_MAX)
    CP B
    JR C,CAP_STAGE_LIMIT_READY
    LD A,B ; min(stage allowance, configured0..10 shot ceiling).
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
    ASSERT $ == CAP_NATIVE_SCAN
    LD A,(CAP_REQUEST+1)
    AND A
    JR NZ,CAP_NATIVE_SCAN_READY ; Extra destination already selected and bounded.
    LD A,(CAP_NATIVE_MAX)
    AND $0F
    RET Z
    CP B
    JR NC,CAP_NATIVE_SCAN_READY
    LD B,A ; Narrow only ordinary center-allocation eligibility, never entries/orbs.
CAP_NATIVE_SCAN_READY:
    JP $32E2 ; Native EXX/free-slot loop; policy is checked only before the loop.
    DEFS CAP_BOOT_EXTRA-$,0
    ASSERT $ == CAP_BOOT_EXTRA
    LD A,4
    CALL $23A0 ; CAP_LOAD_PAGE in the main-CPU source.
    LD DE,CAP_DENSITY_TABLE
    LD BC,132
    LDIR ; Data only, in existing main RAM; no code crosses the stack guard.
    LD A,5
    CALL $23A0 ; New shared helper is copied directly to A720..A7EF.
    JP TUNE_BOOT ; Load private source page6, then restore resident page3.
    DEFS $9C00-$,0
    ENT
    ASSERT $ == $F998
    DISP $9EB0
    INCLUDE "../capacity/stars.asm"
    ASSERT $ <= PROG_FIRE_BITS
    DEFS PROG_FIRE_BITS-$,0
    DB 1,2,4,8,16,32,64,128 ; Shared firing one-hot table, not executable.
    DEFS $9F18-$,0
    ENT
    ASSERT $ == $FA00
