; Both spinner arms use the same 24-byte tail. The sign change in
; the other arm precedes 468B. Keep the independent entry at 4683.
    ASSERT $ == $466B
    JR $468B
    ASSERT $ == $466D
; A=0 for one logical regular tick, 2 for a combined pair.
; ADD HL preserves Z. Test once and use the flag for both components.
    AND A
    LD L,(IX+2)
    LD H,(IY+3)
    INCLUDE "../progression/angle-increments.asm"
    LD (IY+3),H
    LD (IX+2),L
    JP $11A1
    ASSERT $ == $4683
