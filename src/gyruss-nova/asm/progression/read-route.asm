; Compiled heading/duration pairs. The low seven selector bits choose
; a word on page 57. Doubling drops the reflection bit, retained in C.
; All table entries fit on that page. The route itself may cross a page.
    ASSERT $ == $26EF
READ_ENEMY_ROUTE_STEP:
    LD A,(IX+5)
    LD C,A
    ADD A,A
    ADD A,$7E
    LD L,A
    LD H,$57
    LD A,(HL)
    INC L
    LD H,(HL)
    LD L,A
    LD A,(IX+6)
    ADD A,A
    RST $08
    CP $FE
    JR NC,ROUTE_END
    BIT 7,C
    JR Z,ROUTE_STORE
    LD B,A
    LD A,$80 ; Native 006D. Verified against the source build.
    SUB B
ROUTE_STORE:
    LD (IX+1),A
    INC HL
    LD A,(HL)
    LD (IX+7),A
    INC (IX+6)
    RET
    DEFS $271C-$,0
ROUTE_END:
    JR Z,ROUTE_EXIT
    LD A,($91AE)
    AND A
    LD A,2
    JR Z,ROUTE_SET_STATE
    LD A,4
ROUTE_SET_STATE:
    LD (IX+10),A
    RET
ROUTE_EXIT:
    LD (IX+10),5
    LD (IX+11),$C0
    RET
    ASSERT $ == $2735
