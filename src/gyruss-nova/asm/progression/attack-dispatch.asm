; Extra Chance multipliers still require the full entry clock.
; In combat, run each independent handler just once on the real frame.
; States 0, 1, 4 and 6 retain the existing entry and landing paths.
    LD HL,SPEED_ENTRY_TICKS
    LD A,($91AE)
    AND A
    JR NZ,ENTRY_CLOCK
    LD A,(IX+10)
    CP 2
    JR C,ENTRY_CLOCK
    AND $FD
    CP 4
    JP NZ,$0BEC
ENTRY_CLOCK:
    LD B,(HL)
    INC L
    INC L
    LD C,(HL)
    INC C
    LD A,B
    DEC A
    JP NZ,$0BC8
    LD A,C
    LD ($9400),A
    CALL $0BEC
    JP SPEED_RESTORE
