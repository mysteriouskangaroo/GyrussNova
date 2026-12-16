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
    LD ($9610),A ; $517C: native fresh-stage clear, called only by0E2C with A=0.
    JP $5052 ; Eligibility only; first live scheduler tick creates the center ring.
    ASSERT $ == $5182
    ASSERT $ == $5182
