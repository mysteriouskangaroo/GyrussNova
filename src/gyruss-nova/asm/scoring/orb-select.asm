; Former duplicate pointer rows8/9.900F increments at allocation:1/2 are
; original groups,3 is BOTH random-three and subsequent random-four groups.
    ASSERT $ == $5192
NOVA_ORB_AWARD_SELECT:
    LD A,($900F)
    CP 3
    JP C,$2B04 ; Keep original table, packets and first-two-group behavior.
    LD HL,$928E
    LD A,(HL)
    INC (HL)
    JP $5172
    ASSERT $ == $51A2
