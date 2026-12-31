; The second page replaces A600 only. The sprite tails keep running
; the shared guide code. The first entry is called at the end of the hold.
    ASSERT $ == $EC20
    DISP $A600
    CALL $4104 ; Native control and integrity checks before the demo.
    JP GUIDE_EXIT
    RET ; No enemy sprite setup on this page.
GUIDE_BONUS_LINES:
    ASSERT $ == $A607
    INCLUDE "../capacity/guide-points.asm"
    ASSERT $ <= $A700
    DEFS $A700-$,0
    ENT
    ASSERT $ == $ED20
