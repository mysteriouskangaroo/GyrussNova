; The two- or three-step advance has already consumed the route duration.
; A holds the last virtual frame. The native selector supplies both deltas.
    LD ($9400),A
    PUSH BC
    CALL $4F16
    POP AF
    RRCA
    CCF ; Carry set only for a two-step batch.
    JP $4905
