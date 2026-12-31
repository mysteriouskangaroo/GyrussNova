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
    ASSERT $ == $3C52
; STAR_LIVE tail. A=0, HL=9918, DE=4. Hide all eight retired
; shot views with four loop branches, leaving HL=9938 and B=0.
    LD B,4
CLEAR_VIEW_PAIR:
    LD (HL),A
    ADD HL,DE
    LD (HL),A
    ADD HL,DE
    DJNZ CLEAR_VIEW_PAIR
    RET
    DEFS $3C5C-$,0
    ASSERT $ == $3C5C
TIME_REQUEST:
    CALL $54FD
    LD A,($9669)
    OR A
    RET Z
    LD A,$F0
POST_PAGE:
    LD ($A7F6),A ; Prepare the results page while the display changes.
    RET
    ASSERT $ == $3C6A
TIME_OFFER:
    CALL $4446
    ; A coin may arrive on the very first offer tick. Use the acknowledged
    ; page, independent of the countdown. Later refreshes see motion data.
    CALL $23A3 ; Native wait services the watchdog and returns HL=A600.
    LD A,(HL)
    CP $21 ; Only the time page starts with LD HL,nn.
    RET NZ
TIME_SHOW:
    CALL $A600
    LD A,3
    JR POST_PAGE ; Restore the resident motion page from fixed ROM.
    ASSERT $ == $3C7B
GUIDE_LOAD:
    LD A,$F1
    CALL $23A0 ; Wait for both sprite tails and the motion page.
    JP $A1C8
    ASSERT $ == $3C83
    LD HL,$A3DF
    LD C,5
    JP END_LINE
    DEFS $3C8B-$,0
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
