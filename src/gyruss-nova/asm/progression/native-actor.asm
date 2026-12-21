; All eleven rows have native movement when the compiler targets this
; helper. FE startup, explosions and effects still use the full dispatcher.
    LD A,(IX+0)
    AND A
    RET Z
    INC A
    JP NZ,$2518
    JP $1EFB
