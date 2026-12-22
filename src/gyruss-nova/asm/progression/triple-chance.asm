; Exits supply a count. Formations enter at 4999 with count minus
; one. Keep both increments from 4F11 for any remaining distance.
    ASSERT $ == $4998
    DEC A
    ASSERT $ == $4999
    PUSH AF
    CALL $4F11
    POP AF
    AND A
    RET Z
    JP $3166
    DEFS $49A4-$,0
