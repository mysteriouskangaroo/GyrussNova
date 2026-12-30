END_SECOND:
    DW $86B4
    DB $B4,$FF,$83,$B4,$88,$C1,$87,$83,$B0,$B2,$C3,$9E ; WE WISH YOU
    DW $86D5
    DB $34,$E8,$E8,$83,$FC,$87,$FF,$83,$E7,$FF,$C1,$FC,$67,$9E ; ALL THE BEST!
    DW $86B8
    DB $0D,$83,$8F,$76,$6E,$6E,$6E,$83,$F6,$9E ; X 25000 =
END_POINTS:
    DB $00,$50,$02 ; 25,000 in packed BCD
END_FINAL:
    DW $86BB
    DB $25,$88,$29,$34,$E8,$83,$C1,$03,$B2,$BF,$FF,$9E ; FINAL SCORE
    ASSERT $ == $3EBC
TRIP_HUD:
    CALL $16FF ; Finish the native stage number first.
    LD HL,TRIP_LABEL
    LD DE,$86BF ; x8..15, between reserves and CREDIT
    LD C,5
    CALL $07EF
    LD A,$25 ; Private slash glyph in bank 1.
    LD ($81FF),A
    LD A,($9609) ; Active player, zero-based board. Earth stays on this trip.
    LD B,0 ; Return 1 + floor(board / 24).
TRIP_DIVIDE:
    INC B
    SUB 24
    JR NC,TRIP_DIVIDE
    LD A,B
    LD DE,$861F
    JP $078E
TRIP_LABEL:
    DB $FC,$BF,$88,$6A,$83,$83,$F5,$C0,$9E ; TRIP #/4
    DEFS $3EED-$,0
    ASSERT $ == $3EED
RANK_WAIT:
    ; State 11 normally animates stars. A finisher below fifth place
    ; arrives with a pending native clear instead of initials entry.
    LD A,($9408)
    AND A
    JP Z,$3831
    CALL $0207
    RET NZ
    JP $143E
    ASSERT $ == $3EFB
    LD E,9
    JP $146D
