; Owned $52EB-$5328; source-defined warning implementation.
ENTRY_FORECAST:
    LD IX,$9B24
    XOR A
    LD (IX+2),A
    LD (IX+3),A
    LD (IX+6),A
    LD (IX+7),A
    ; Virtual zero fractions only. Bins are proved against every actual retained
    ; fractional start and both chance clock phases; live actor state is untouched.
    LD IY,$9B08
    CALL $0454
    LD (IY+3),A
    LD (IY+0),$FF
    INC HL
    CALL $0474
    LD (IX+5),A
    LD (IX+10),1
    JP $549E

    ASSERT $ <= $5318
    DEFS $5318-$,$00
; Two packed angles per duplicate profile pair, plus their opposite positions.
; C retains the random selector. Metadata RST08 preserves BC and DE.
ENTRY_SELECT_BIN:
    CP 12
    JR C,ENTRY_BIN_INDEX
    ADD A,4 ; Skip native borrowed154C..154F between the two12-byte banks.
ENTRY_BIN_INDEX:
    LD HL,$1540
    RST $08
    LD B,A
    BIT 6,C
    LD A,B
    JP $5666
    ASSERT $ <= $5329
    DEFS $5329-$,$00
