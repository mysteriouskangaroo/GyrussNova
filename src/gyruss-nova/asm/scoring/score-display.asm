SCORE_DRAW_P1: ; Native0755 public entry.
    LD DE,$87A1 ; x0,y8; eight cells.
    LD HL,$9B34
    LD C,$10
    JR SCORE_DRAW
SCORE_DRAW_P2: ; Native075F public entry.
    LD DE,$8521 ; x160,y8.
    LD HL,$9B39
    LD C,$10
    JR SCORE_DRAW
SCORE_DRAW_HIGH: ; Native0769 public entry.
    LD DE,$8661 ; x80,y8.
    LD HL,$940F
    LD C,$11
SCORE_DRAW: ; Native0771 is also the five-byte row renderer.
    LD B,0
    CALL SCORE_DIGIT
    RST $20
    DEC HL
    CALL SCORE_DIGIT
    RST $20
    DEC HL
    JR SCORE_DRAW_LOW
    ASSERT $ <= $077F
    DEFS $077F-$,0
; Keep077F..079D's credit-byte renderer and raw glyph/color writer native.
