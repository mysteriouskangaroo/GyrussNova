; BC and DE retain the fixed-point increments for the whole segment.
    DEC A
    CALL NZ,$4EF6
    JP $4EF6
    ASSERT $ == $316D
; B is the remaining distance minus one. Fall through to the single
; final Chance render, including on third-step frames.
    LD A,B
    CALL $4999
