    ASSERT $ == $26EF
; +05&7F indexes pointer table577E;2*+06 reads angle/value pair. Selectorbit7 mirrors angle. FF/FE are state transitions.
READ_ENEMY_ROUTE_STEP:
    LD A,(IX+0x5) ; $26EF | DD7E05
    LD C,A ; $26F2 | 4F
    LD HL,0x577e ; $26F3 | 217E57
    AND 0x7f ; $26F6 | E67F
    RST 0x0010 ; $26F8 | D7
    EX DE,HL ; $26F9 | EB
    LD A,(IX+0x6) ; $26FA | DD7E06
    ADD A,A ; $26FD | 87
    RST 0x0008 ; $26FE | CF
    CP 0xff ; $26FF | FEFF
    JR Z,0x271c ; $2701 | 2819
    CP 0xfe ; $2703 | FEFE
    JR Z,0x272c ; $2705 | 2825
    BIT 0x7,C ; $2707 | CB79
    JR Z,0x2710 ; $2709 | 2805
    LD B,A ; $270B | 47
    LD A,(0x006d) ; $270C | 3A6D00
    SUB B ; $270F | 90
    LD (IX+0x1),A ; $2710 | DD7701
    INC HL ; $2713 | 23
    LD A,(HL) ; $2714 | 7E
    LD (IX+0x7),A ; $2715 | DD7707
    INC (IX+0x6) ; $2718 | DD3406
    RET ; $271B | C9
    LD A,(0x91ae) ; $271C | 3AAE91
    AND A ; $271F | A7
    JR NZ,0x2727 ; $2720 | 2005
    LD (IX+0xa),0x2 ; $2722 | DD360A02
    RET ; $2726 | C9
    LD (IX+0xa),0x4 ; $2727 | DD360A04
    RET ; $272B | C9
    LD (IX+0xa),0x5 ; $272C | DD360A05
    LD (IX+0xb),0xc0 ; $2730 | DD360BC0
    RET ; $2734 | C9
    ASSERT $ == $2735
