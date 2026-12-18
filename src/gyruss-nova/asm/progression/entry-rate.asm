; Reclaimed chance-only extra-movement helper0BBC..0BE6. Route movement is
; now native-sized and the complete actor clock supplies all speed changes.
    ASSERT $ == SPEED_ENTRY_RATE_PREP
    LD A,($91AE)
    AND A
    LD A,($9B2D)
    JR NZ,SPEED_CHANCE_RATE
    AND 3
    ADD A,4
    ADD A,A
    ADD A,A
    JR SPEED_ENTRY_RATE_STORE
SPEED_CHANCE_RATE:
    LD B,A
    AND 3
    ADD A,4
    LD C,A
    LD A,B
    RLCA
    RLCA
    AND 3
    ADD A,4
    LD B,A
    XOR A
SPEED_RATE_PRODUCT:
    ADD A,C
    DJNZ SPEED_RATE_PRODUCT
SPEED_ENTRY_RATE_STORE:
    LD (SPEED_ENTRY_RATE),A
    RET
    ASSERT $ <= $0BE7
    DEFS $0BE7-$,0
