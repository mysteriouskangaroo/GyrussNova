; A straight Chance batch takes two or three single-size increments.
    PUSH BC
    CALL $4F11
    POP AF
    RRCA
    CALL C,$4EF6
    JP $3166
