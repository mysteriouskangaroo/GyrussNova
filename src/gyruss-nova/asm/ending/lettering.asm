; Direct text uses the existing tile/color writer. 07EF returns on
; the 9E terminator. Step over it before the next addressed line.
END_LINE:
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    CALL $07EF
    INC HL
    RET
END_MESSAGE:
    DW $86E4
    DB $B0,$B2,$C3,$BF,$83,$FF,$F1,$FF,$BF,$B0,$83,$FF,$34,$BF,$25,$9E ; YOUR EVERY EARF
    DW $8706
    DB $FC,$BF,$88,$6A,$83,$34,$BF,$FF,$83,$03,$B2,$A5,$6A,$E8,$FF,$FC,$FF,$67,$9E ; TRIP ARE COMPLETE!
    DW $86E9
    DB $03,$B2,$29,$C2,$BF,$34,$FC,$C3,$E8,$34,$FC,$88,$B2,$29,$67,$9E ; CONGRATULATION!
    ASSERT $ == $3C8B
    LD HL,$8511
    RET
    ASSERT $ <= $3C90
    DEFS $3C90-$,0
    DB 4 ; 3527 reads the attract-mode selector here.
    ASSERT $ == $3C91
RANK_INSERT:
    PUSH AF
    RRCA
    LD C,A
    LD A,5
    SUB C
    LD C,A ; B=0 after score LDDR.
    LD HL,$9B3E
    LD DE,$9B3F
    LDDR
    LD A,($9609)
    INC A ; zero reserved for the built-in records
    LD (DE),A
    POP AF
    JP $3C8B
    ASSERT $ <= $3CA9
    DEFS $3CA9-$,0
