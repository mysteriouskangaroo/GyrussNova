; Native expired-enemy dispatch, with exact48/88 attribute recognition.
; (attribute-48)&BF is zero ONLY for48/88, saving two bytes for a safe
; cohort-death gate. Center attackers cannot consume incoming-kill ordinals.
    ASSERT $ == $2A4B
NOVA_EXPIRED_ENEMY:
    LD A,(IY+2)
    SUB $48
    AND $BF
    JR Z,NOVA_EXPIRED_ENEMY_CLEAR
    LD A,($9601)
    AND A
    JR NZ,NOVA_ENTRY_ENEMY_DEATH
    LD A,(IX+9)
    CP $28
    JP Z,$2AF1
    CP $2C
    JP Z,$5192
    LD A,($9605)
    DEC A
    JR Z,$2AEB
NOVA_EXPIRED_ENEMY_CLEAR:
    XOR A
    LD (IX+0),A
    LD (IY+0),A
    LD (IY+4),A
    LD HL,$9605
    DEC (HL)
    RET
NOVA_ENTRY_ENEMY_DEATH:
    LD HL,$91FE
    CALL CAP_COHORT
    JR NZ,NOVA_EXPIRED_ENEMY_CLEAR
    ASSERT $ == $2A84
