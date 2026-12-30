; Owned $5428-$5465; source-defined warning implementation.
ENTRY_COMPONENT:
    LD C,A
    AND $7F
    CP 64
    JR C,ENTRY_COMPONENT_INDEX
    JR NZ,ENTRY_FOLD
    INC A ; The quarter turn shares index 63 with its neighbor at 65.
ENTRY_FOLD:
    NEG
    ADD A,128
ENTRY_COMPONENT_INDEX:
    LD HL,$570E
    RST $08 ; Native lookup preserves BC.
    CALL TUNE_MUL ; Same unsigned A*E. Preserves the profile in B and angle in C.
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
    LD H,A
    LD A,B
    CP $3A ; Low Curl, both catalog variants. Other streams use nearest side.
    JR NZ,ENTRY_NEAREST_SIDE
    ; PUSH AF / POP DE kept the signed Y flags in E before row centering.
    ; Low Curl never exits on the horizontal axis. Reflecting the route
    ; reverses travel. In the lower half an unreflected curl moves left.
    ; Bit 2 chooses the neighbor only. Bits 7..3 keep the arrow on the
    ; first crossing, with the D behind the outgoing ship in either case.
    LD A,($9B29)
    XOR E
    LD A,H
    SET 2,A
    RET P
    RES 2,A
    RET
ENTRY_NEAREST_SIDE:
    LD A,H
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

    ASSERT $ <= $5466
    DEFS $5466-$,$00
