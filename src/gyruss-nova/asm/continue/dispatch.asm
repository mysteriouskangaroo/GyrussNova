    LD A,$FD
    LD ($943B),A
    CALL $3831
    LD A,($9669)
    AND A
    JP NZ,OFFER_UPDATE
    LD HL,$9465 ; attract-mode expiry
    DEC (HL)
    RET NZ
    JP $427A
    ASSERT $ == $426C
NAME_CREDITS:
    CALL $4457
    LD A,($9440)
    AND A
    RET NZ
    JP $135A
    DEFS $4278-$,0
    DB $16 ; Sound command for $5DA4.
