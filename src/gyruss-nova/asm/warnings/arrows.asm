; Owned $54F8-$5535. Measured per-formation outgoing path,16 upright bearings.
ENTRY_ARROW_CODE:
    LD A,($9B04)
    AND $F8
    LD B,A
    LD A,($9B29)
    RLCA
    LD A,B
    JR NC,ENTRY_ARROW_BEARING
    NEG ; Route-bit7 reflects the measured offset and curve sense together.
ENTRY_ARROW_BEARING:
    LD C,A
    LD A,($9B0B)
    ADD A,C
    ADD A,8
    RRCA
    RRCA
    RRCA
    RRCA
    AND 15
    LD HL,ENTRY_ARROW_BASE_CODES
    RST $08 ; Native0008 preserves BC.
    BIT 7,C
    RET Z
    INC A ; Counterclockwise glyph is base+1, same outgoing bearing.
    RET
ENTRY_ARROW_BASE_CODES:
    DB $1A,$1E,$22,$31,$47,$49,$4F,$55,$68,$74,$79,$7B,$7E,$88,$8A,$99
    ASSERT $ <= $552D
    DEFS $552D-$,$00
ENTRY_EMANATION_CODES:
    DB $01,$04,$06,$09,$0C,$0E
    ASSERT $ <= $5536
    DEFS $5536-$,$00
