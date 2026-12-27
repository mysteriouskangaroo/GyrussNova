; Owned $5428-$5465; source-defined warning implementation.
ENTRY_COMPONENT:
    LD C,A
    AND $7F
    CP 64
    JR C,ENTRY_COMPONENT_INDEX
    NEG
    ADD A,128
    CP 64
    JR NZ,ENTRY_COMPONENT_INDEX
    DEC A
ENTRY_COMPONENT_INDEX:
    LD HL,$570E
    RST $08 ; Native lookup preserves BC.
    LD HL,0
    LD D,H
    LD B,8
ENTRY_MULTIPLY:
    ADD HL,HL
    RLCA
    JR NC,ENTRY_MULTIPLY_NEXT
    ADD HL,DE
ENTRY_MULTIPLY_NEXT:
    DJNZ ENTRY_MULTIPLY
    LD A,H
    BIT 7,C
    RET Z ; Radius is 15, 16, 24 or 108, so neither signed component can overflow.
    NEG
    RET

; Nudge the projected center before choosing the neighboring symbol.
; On the left arc, retained fractions can put the ship a few pixels
; farther left. Keep the extreme edge and center exits unmodified.
; A = projected X - 8. Intervals are checked over all 16 rotations.
ENTRY_ROUND_PAIR:
    CP 78
    RET NC ; Outside [8,86)
    INC A
    CP 57
    RET NC ; [64,86) +1
    DEC A
    DEC A
    CP 31
    RET NC ; [40,64) -1
    DEC A
    DEC A ; [8,40) -3
    RET

    ASSERT $ <= $5460
    DEFS $5460-$,$00
ENTRY_SECONDARY_SETUP_RETURN:
    POP HL
    LD IX,$9010
    RET
    ASSERT $ == $5466
    DEFS $5466-$,$00
