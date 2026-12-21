; Mixed workbooks retain the cheap dispatch on unaccelerated boards.
    LD A,($9B2D)
    AND $CF
    JP Z,$0BEC
SPEED_ACTOR_SCALED:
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
    LD A,B
    DEC A
    CALL NZ,$0BC8
SPEED_ACTOR_LOOP:
    LD A,B
    SRL A ; Boolean: counts2/3 are intermediate; count1 is the final tick.
    LD (SPEED_EXTRA),A
    LD A,C
    LD ($9400),A
    PUSH BC
    CALL $0BEC ; Same FF/FE/inactive behavior, shared by native and scaled paths.
    POP BC
    INC C
    DJNZ SPEED_ACTOR_LOOP
    JP SPEED_RESTORE ; Final iteration already cleared SPEED_EXTRA.
    ASSERT $ == $A6F5
; The guard left the remaining route duration in D. Dispatch fire and
; paint exactly once at the last virtual phase. Both use the real fire gate.
STRAIGHT_ENTRY:
    POP HL ; Discard TRY_STRAIGHT's return address.
    LD (IX+7),D
    LD A,B
    ADD A,C
    DEC A
    JP $1EFB
