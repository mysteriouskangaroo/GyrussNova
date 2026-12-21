; Live FF object from 4905. Count once, even when a turn needs two headings.
    LD HL,$922E
    INC (HL)
    LD A,($9000)
    INC A ; A6BB takes Z only for a live player.
    JP SPEED_ACTOR
