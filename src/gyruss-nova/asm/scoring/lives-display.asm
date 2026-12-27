; Erase-only42DC / public command6 handler42EE. One ship plus spare count.
; Reuse only the old ship-display routine and its private position table.
    ASSERT $ == $42DC
LIFE_ERASE:
    LD BC,$1211 ; Clear life and trip fields together on exit.
    ASSERT $ == $42DF
    LD DE,-33
    LD HL,$879E
    XOR A
LIFE_CLEAR:
    ; 83 is blank only in bank 0. Clear with 00 (blank in both
    ; banks), then retire the bank bits before a screen fill uses 83.
    LD (HL),A
    INC HL
    LD (HL),A
    ADD HL,DE
    DJNZ LIFE_CLEAR
    JR LIFE_CLEAR_BANK
LIFE_DRAW:
    ASSERT $ == $42EE
    CALL $3D73 ; Clear x0..6 on redraw, leave the trip field alone.
    LD A,($9669)
    AND A
    RET Z ; Attract: clear the old HUD without adding a counter.
    LD HL,$F4F2 ; Private bank1 copy of native ship artwork, shifted down4px.
    LD ($877E),HL
    JR LIFE_DRAW_CONTINUE
    ASSERT $ <= $42FE
    DEFS $42FE-$,0
; Native06EE's unchanged JP NZ42FE is a failed-integrity path. This entry must
; never become a harmless HUD return when reclaiming the old renderer.
LIFE_CHECKSUM_FAILURE:
    RST $00 ; Reset vector04EA resets SP and reruns the unchanged startup checks.
    ASSERT $ == $42FF
LIFE_DRAW_CONTINUE:
    LD HL,$F3EE
    LD ($879E),HL
    LD HL,$2222 ; Bank1; original ship palette02, both columns and both rows.
    LD ($837E),HL
    LD ($839E),HL
    LD DE,$875F ; x24,y248: beside the ship, centered on its visible artwork.
    CALL $54AC ; max(total lives-1,0): only spare ships are displayed.
    LD L,100
    CALL LIFE_DIGIT
    LD L,10
    CALL LIFE_DIGIT
    JP $078E ; Always display ones, even on the last ship.
LIFE_DIGIT:
    LD H,$FF
LIFE_DIVIDE:
    INC H
    SUB L
    JR NC,LIFE_DIVIDE
    ADD A,L
    LD L,A
    LD A,H
    CALL $531D ; Leading zero suppression leaves HL intact.
    LD A,L
    RET
LIFE_CLEAR_BANK:
    LD H,B ; B=0 after DJNZ. Keep C=11 for the digit writer.
    LD L,B
    LD ($837E),HL
    LD ($839E),HL
    RET
    ASSERT $ <= $4338
    DEFS $4338-$,0
