; Spinner orbit: countdown24; native angular steps-1/0/+1, then route9.
    DEC (IX+0x8) ; $4713
    JR Z,0x474f ; $4716
    LD A,0xff ; $4718
    ADD A,(IX+7) ; $471A | Later groups rotate together and retain their separation.
    ADD A,(IY+0x3) ; $471D
    LD (IY+0x3),A ; $4720
    CALL 0x473c ; $4723
    LD A,(IX+0x8) ; $4726
    LD B,0xfc ; $4729
    CP 0xc ; $472B
    JR NC,0x4731 ; $472D
    LD B,0xfe ; $472F
    LD A,(IY+0x2) ; $4731
    ADD A,B ; $4734
    LD (IY+0x2),A ; $4735
    LD (IY+0x6),A ; $4738
    RET ; $473B
    DB $DD,$7E,$09,$3D ; $473C
    DB $28,$03,$C3,$4B,$30,$3A,$0E,$93,$A7,$CA,$C4,$30,$C3,$4B,$30 ; $4740
