; Preserve native last-enemy and opening-orb/power-up awards. Share the tiny
; popup tail, removing2AEB's dead state3C store (2B2C immediately writes20).
; The freed bytes let power-up orbs join the spread group's kill sequence.
    ASSERT $ == $2AEB
NOVA_NATIVE_LAST_ENEMY_AWARD:
    LD E,$0B
    LD A,$2B
    JR NOVA_NATIVE_ORB_POPUP
    ASSERT $ == $2AF1
NOVA_POWERUP_ORB_AWARD:
    LD A,($900F)
    CP 3
    JP NC,$519A ; Same spread hit-counter load/increment as ordinary orbs.
    LD E,6
    LD A,$2A
NOVA_NATIVE_ORB_POPUP:
    LD (IY+1),A
    LD D,4
    JR $2B2C
    ASSERT $ == $2B04
NOVA_ORB_AWARD:
    LD HL,$928E
    LD A,(HL)
    INC (HL)
    CP 3
    JR C,NOVA_ORB_AWARD_INDEX
    LD A,2
NOVA_ORB_AWARD_INDEX:
    LD HL,$930E ; Normalized0/1: same index=count+2*power, one byte shorter.
    ADD A,(HL)
    ADD A,(HL)
    ADD A,A
    LD HL,$2B22
    RST $08
    LD (IY+1),A
    INC HL
    LD E,(HL)
    LD D,4
    JR $2B2C
    ASSERT $ == $2B22
