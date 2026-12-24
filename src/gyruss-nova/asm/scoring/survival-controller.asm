; Survival wave controller. Same ten movers and36 target identities.
    ASSERT $ == $5052
SURV_FLAG:
    ; Total9609/raw960B retain equal phase mod4 across native wraps and saves.
    ; Reset the normalized mode first; callers reload HL before using it.
    LD HL,$961F
    LD (HL),0
    CALL $0DDB ; TUNING_STAGE, including player-local counter rollover.
    SUB 6
    JR C,SURV_FLAG_RETURN
    AND 3
    JR NZ,SURV_FLAG_RETURN
    INC (HL)
    CALL $35AF ; Reconstruct destinations only, never alive state/output art.
SURV_FLAG_RETURN:
    LD A,($960A)
    RET
    ASSERT $ == $506A
LAST_ENEMY_AWARD_INDEX:
    LD HL,$9000
    AND (HL) ; FF live; F0/B4/00 pending death all have bit0 clear.
    ;1857 changes F0 to fixed B4 before22F3 expires enemies. A new life
    ;already has961D bit7 set; FE entry cannot have carried-over live shots.
    LD B,A
    ADD A,A
    ADD A,B
    JP $2ACA ; Existing1000/2500 popup and500-point BCD packet queue.
SURV_ORB_OR_ATTACK:
    ASSERT $ == $5074
    LD A,($924E)
    AND A
    JP NZ,$3481 ; Native specials have priority once the entry cohorts finish.
    JP SURV_ATTACK
    DEFS $5080-$,0
SURV_SCHEDULE:
    LD A,($961F)
    AND A
    JP NZ,SURV_ACTIVE
    LD A,($9601)
    AND A
    JP Z,$3257 ; Native orb/population/attack gates after ordinary entries.
    JP $3530
    DEFS $5092-$,0
    ASSERT $ == $5092
SURV_COHORT_DEATH:
    LD A,($961F)
    AND A
    JR Z,SURV_COUNT_COHORT_DEATH
    LD A,IXL
    CP $30
    RET C ;9010/9020 center attackers are outside the current entry cohort.
SURV_COUNT_COHORT_DEATH:
    DEC (HL) ; HL=91FE; retain native zero transition for the formation award.
    RET
    ASSERT $ == $509F
SURV_CAP:
    LD A,($961F)
    AND A
    JR Z,SURV_CAP_NATIVE
    LD A,1 ; One ordinary center attacker throughout survival, plus native specials.
    SCF
    RET
SURV_CAP_NATIVE:
    LD A,($9605)
    CP 22
    RET NC
    LD A,10
    RET ; CP22 already returned carry; preserve that low-population result.
SURV_BARRIER:
    LD HL,$9010
    LD B,10
    LD A,($961F)
    AND A
    RET Z
    LD HL,$9030
    LD B,6
    RET
    ASSERT $ == $50C2
SURV_BATCH:
    CALL $0320
    LD B,A
    LD A,($961F)
    AND A
    LD A,B
    RET Z
    LD IX,$9030
    LD IY,$9820
    LD A,6
    JP TUNE_RELEASE_COUNT
SURV_SCORE:
    LD A,($961F)
    AND A
    JR Z,SURV_SCORE_DONE
    LD B,10
    LD DE,$0406
SURV_SCORE_LOOP:
    RST $38
    DJNZ SURV_SCORE_LOOP
SURV_SCORE_DONE:
    LD A,$FF
    LD ($960C),A
    RET
SURV_COORDS:
    LD A,(IX+9)
SURV_NATIVE_COORDS:
    ASSERT $ == $50F0
    ADD A,A
    ADD A,$60
    LD L,A
    LD H,$37
    LD A,(HL)
    LD (IX+12),A
    INC HL
    LD A,(HL)
    LD (IX+13),A
    RET
    ASSERT $ == $5100
SURV_SEED_ART:
    CALL $3E26 ; ARMOR_ROLL, C is the new identity.
    JP $30E4 ; Seed every pose immediately, bypassing the 1-in-8 refresh gate.
    DEFS $5106-$,0
SURV_AFTER_ENTRIES:
    ASSERT $ == $5106
    LD A,($9010)
    AND A
    RET NZ ; Native orb-busy fallback must also find9010 free, never a second slot.
    JP SURV_ORB_OR_ATTACK
    DEFS $5110-$,0
    ASSERT $ == $5110
; Native identity/ring order is now direct. The redundant36-byte identity
; map supplies controller storage without changing any parking positions.
SURV_ACTIVE:
    LD A,($9601)
    AND A
    JP Z,SURV_AFTER_ENTRIES
    LD A,($913E)
    CP 3
    CALL NC,SURV_ATTACK ; Never allocate a new attacker with a new cohort.
    JP $3530
SURV_ATTACK:
    LD A,($9010)
    AND A
    RET NZ ; Only one independent center attacker; do not scan while occupied.
    LD A,1
    LD ($921E),A ; One native transfer;333A consumes it without underflow.
    JP $3280 ; Seek one of the native eight candidate groups each free frame.
SURV_SEED_DONE:
    ASSERT $ == $512F
    LD A,12
    LD ($9602),A
    XOR A
    LD ($916E),A ; First attack searches seeded IDs0..4 immediately.
    RET
; Fresh regular-stage ship arrival:0D97 has waited for1BE0 A=0 and172E
;has reset the ship.0DA2 calls here before writing native942C=4. The next
;visible new-level frame includes the center enemies; travel stays untouched.
;Death/resume enters4 directly, never0DA2; F1's native0DBA still passes here.
SURV_ANNOUNCE:
    ASSERT $ == $5139
    LD A,($961F)
    AND A
    CALL NZ,SURV_SEED
    LD A,($5859) ; Replay0DA2's native load of next substate4.
    RET ; Caller stores942C then executes the unchanged round-end integrity check.
SURV_ENDCODE:
    ASSERT $ <= $5145
    DEFS $5145-$,0
LAST_ENEMY_AWARD:
    ASSERT $ == $5145
    LD A,($961D)
    CPL
    RLCA ; Original bit7 inverted into bit0: no death on this stage.
    LD HL,$961F ; Normalized survival mode0/1, per-player saved state.
    AND (HL)
    JP LAST_ENEMY_AWARD_INDEX
    DEFS $5152-$,0
    ASSERT $ == $5152
SURV_SEED EQU $39F7
