; The formation build has no state-to-clock table or virtual fire.
; Both short pieces share their space with those general helpers.
    ASSERT $ == $A6A3
    LD A,($9400)
    LD (SPEED_REAL),A
    LD A,($9B2D)
    AND 3
    JR SPEED_FIRE
