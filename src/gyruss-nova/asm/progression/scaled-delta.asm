; 44F4 computes the identical six player angles and returns. Only the
; accelerated configuration borrows this duplicate inline sequence.
    ASSERT $ == $191F
    CALL $44F4
    JR $1940
; The angular and radial words stay in DE and BC through the entire
; batch. Same lookup as 4EDB, with no implicit position write.
    ASSERT $ == $1924
    LD A,(IX+1)
    ADD A,4
    LD BC,$FFF0
    CP $40
    JR NC,DELTA_OFFSET
    LD BC,$0030
DELTA_OFFSET:
    RRCA
    RRCA
    AND $3E
    RST $18
    LD E,(HL)
    INC HL
    LD D,(HL)
    ADD HL,BC
    LD B,(HL)
    DEC HL
    LD C,(HL)
    RET
    ASSERT $ == $1940
