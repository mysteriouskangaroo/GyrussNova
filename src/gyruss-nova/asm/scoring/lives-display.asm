; Erase-only42DC / public command6 handler42EE. One ship plus spare count.
; Reuse only the old ship-display routine and its private position table.
    ASSERT $ == $42DC
LIFE_ERASE:
    LD BC,$0C11 ;12 columns to clear, native yellow score color11; B ends at0.
    LD DE,31
    LD HL,$869E
LIFE_CLEAR:
    LD (HL),$83
    INC HL
    LD (HL),$83
    ADD HL,DE
    DJNZ LIFE_CLEAR
    RET
LIFE_DRAW:
    ASSERT $ == $42EE
    CALL LIFE_ERASE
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
    LD H,$FF
LIFE_HUNDREDS:
    INC H
    SUB 100
    JR NC,LIFE_HUNDREDS
    ADD A,100
    LD L,A
    LD A,H
    CALL $531D ; Write a digit; advance only after a visible digit.
    LD H,$FF
    LD A,L
LIFE_TENS:
    INC H
    SUB 10
    JR NC,LIFE_TENS
    ADD A,10
    LD L,A
    LD A,H
    CALL $531D
    LD A,L
    JP $078E ; Native numeric glyph writer: ones always shown, including0.
    ASSERT $ <= $4338
    DEFS $4338-$,0
