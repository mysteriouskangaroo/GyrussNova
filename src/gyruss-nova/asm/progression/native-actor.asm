; Both single-pass modes count live FF objects at 1EFB.
; FE startup, explosions and effects still use the full dispatcher.
    LD A,(IX+0)
    AND A
    RET Z
    INC A
    JP NZ,$2518
    JP $1EFB
