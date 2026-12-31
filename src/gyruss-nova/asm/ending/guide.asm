; Attract-only Z80 page. Request F1 loads the same three regions as the
; ending clock. State 5 enters here once, state 6 re-enters at GUIDE_INPUT.
; Both return through 0F4C for normal star motion and cabinet handling.
    ASSERT $ == $EE90
    DISP $A600
    JP GUIDE_NEXT
    DEFS $A606-$,0
    LD HL,GUIDE_SHIPS
    LD DE,$9810
    LD C,40 ; B=0 after the last row clear.
    LDIR
    RET
GUIDE_NEXT:
    CALL $0E43 ; Remove the ship examples during the row clear.
    CALL $01D6
    LD HL,GUIDE_BONUS_LINES
    LD (GUIDE_LINE),HL
    LD HL,1
    LD (GUIDE_WAIT),HL
    LD A,$F2
    JP $23A0 ; Return from fixed ROM after replacing just A600..A6FF.
    ASSERT $ <= $A628
    DEFS $A628-$,0
GUIDE_SHIPS:
    ; Native paired movers at fixed polar coordinates. Palette 4/7 and
    ; the three successive armor states D, C, 4 use the same ship pose.
    DB 51,$E4,$D4,156,0,$E5,$D4,0
    DB 68,$E4,$D7,164,0,$E5,$D7,0
    DB 60,$E4,$DD,137,0,$E5,$DD,0
    DB 82,$E4,$DC,140,0,$E5,$DC,0
    DB 111,$E4,$D4,146,0,$E5,$D4,0
GUIDE_LINES:
    ASSERT $ == $A650
    INCLUDE "../capacity/guide-ships.asm"
    ASSERT $ <= $A700
    DEFS $A700-$,0
    ENT

    DISP $A1C8
GUIDE_LINE EQU $97D0 ; Idle launch descriptor. Ends before the NMI stack.
GUIDE_WAIT EQU $97D2
GUIDE_INIT:
    CALL $00F9 ; Retain the on-screen copyright check and state advance.
    CALL $01D6 ; Clear the title and scores one row per frame.
    LD HL,GUIDE_LINES
    LD (GUIDE_LINE),HL
    LD HL,1
    LD (GUIDE_WAIT),HL
    ASSERT $ == $A1DA
GUIDE_INPUT:
    LD A,($9440)
    OR A
    JR Z,GUIDE_CREDIT
    LD A,($942E)
    AND $18 ; Free play and either Start button.
    JR NZ,GUIDE_EXIT
GUIDE_CREDIT:
    LD A,($9406)
    OR A ; Coin or service credit.
    JR NZ,GUIDE_EXIT
    LD A,($9408)
    OR A
    JP GUIDE_UPDATE
GUIDE_EXIT:
    CALL $0E43 ; Clear all five paired views before handing back to attract.
    JP $3C77 ; Restore the motion page after the final read.
    ASSERT $ <= $A200
    DEFS $A200-$,0
    ENT

    DISP $A3C8
GUIDE_UPDATE:
    JR Z,GUIDE_CLOCK
    CALL $0207
    RET NZ
    CALL $A606 ; Only the first page needs paired sprites.
GUIDE_CLOCK:
    LD HL,(GUIDE_WAIT)
    DEC HL
    LD (GUIDE_WAIT),HL
    LD A,H
    OR L
    RET NZ
    LD HL,(GUIDE_LINE)
GUIDE_ROW:
    LD A,(HL)
    OR A
    JP Z,$A600 ; Page one changes pages. Page two enters the demo.
    LD C,A
    INC HL
    CALL $3C49
    BIT 5,C ; Bank 1 artwork precedes a bank 0 label. Preserve both flip bits.
    JR NZ,GUIDE_ROW
    LD (GUIDE_LINE),HL
    LD A,(HL)
    OR A
    LD HL,30
    JR NZ,GUIDE_DELAY
    LD HL,909 ; Fifteen seconds after the last line appears.
GUIDE_DELAY:
    LD (GUIDE_WAIT),HL
    RET
    ASSERT $ <= $A400
    DEFS $A400-$,0
    ENT
    ASSERT $ == $F000
