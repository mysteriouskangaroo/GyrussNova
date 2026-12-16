; Survival wave controller. Same ten movers and36 target identities.
    ASSERT $ == $5052
SURV_FLAG:
    LD A,($9609)
    CP 4
    LD A,0
    JR C,SURV_FLAG_DONE
    LD A,($960B)
    AND 3
    CP 2
    LD A,0
    JR NZ,SURV_FLAG_DONE
    INC A
SURV_FLAG_DONE:
    LD ($961F),A
    AND A
    JR Z,SURV_FLAG_RETURN
    CALL $35AF ; Idempotent native identity/ring targets; never changes live state.
SURV_FLAG_RETURN:
    LD A,($960A)
    RET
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
    LD A,($961F)
    AND A
    LD A,(HL)
    RET Z
    LD IX,$9030
    LD IY,$9820
    LD A,6
    LD ($91FE),A
    RET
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
    LD C,(IX+15) ; Force a complete initial view, before any output copy.
    JP $30DB ; Private art helper takes its phase in C, not global9400.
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
    LD A,($9602)
    AND A
    JP Z,SURV_SEED ; First live frame seeds only: no cohort/attack allocation.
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
    ASSERT $ == $5136
    LD A,12
    LD ($9602),A
    XOR A
    LD ($916E),A ; First attack searches seeded IDs0..4 immediately.
    RET
SURV_ENDCODE:
    ASSERT $ <= $5145
    DEFS $5145-$,0
VECTOR_ADVANCE_INNER:
    INC IY
    INC IY
    INC C
    DEC B
    JP NZ,VECTOR_INNER
    JP VECTOR_ADVANCE_OUTER
    DEFS $5152-$,0
    ASSERT $ == $5152
SURV_SEED EQU $39F7
