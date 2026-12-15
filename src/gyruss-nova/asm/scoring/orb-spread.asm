; Former duplicate pointer rows4/5, now unselectable after51D2 folding.
; A is the old per-group hit index. Saturate before the shared glyph lookup.
    ASSERT $ == $5172
NOVA_SPREAD_ORB_AWARD:
    CP 4
    JR C,NOVA_SPREAD_ORB_INDEX
    LD A,3
NOVA_SPREAD_ORB_INDEX:
    INC A ; Shared award index1..4 ->1500/2000/2500/3000.
    JP $2ACA ; Existing500-point packets and native single-sprite popup.
    DEFS $5182-$,$00
    ASSERT $ == $5182
