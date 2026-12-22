; The selected native table is in HL. 4EDB is also a public single
; step for Chance, effects and the diagnostic double-add at 4F37.
    LD A,(SPEED_ENEMY_TICKS)
    CP 2
    JP Z,ATTACK_DOUBLE
    ASSERT $ == $4EDB
    CALL $1924
    JR $4EF6
ATTACK_DOUBLE:
    LD A,(IX+0)
    INC A
    JR NZ,$4EDB ; 2B47 moves a dying actor at its original rate.
    CALL $1924
    XOR A
    JP $466D ; Two fixed-point adds per axis, one coordinate commit.
    ASSERT $ == $4EED
; Use the old countdown as the approach distance and return Z on expiry.
SPINNER_COUNTDOWN:
    LD C,A
    CALL $A6A6
    LD (IX+8),A
    LD A,C
    RET
    ASSERT $ == $4EF6
