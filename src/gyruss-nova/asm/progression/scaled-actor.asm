; Any workbook with accelerated movement retains every complete actor subtick.
    LD A,($9B2D)
    AND $CF ; Ignore Fire bits; Entry/Enemy/Bonus must all be100%.
    JR NZ,SPEED_ACTOR_SCALED
    XOR A
    LD (SPEED_EXTRA),A
    JP $0BEC ; Native real-frame dispatch; no virtual clock or save/restore loop.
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
SPEED_ACTOR_DONE:
    XOR A
    LD (SPEED_EXTRA),A
    JP SPEED_RESTORE
