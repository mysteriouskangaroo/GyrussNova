; Chance takes one increment per tick. Keep both components returned
; by 4F11, using the store tail once more only for a double step.
    PUSH BC
    CALL $4F11
    POP AF
    AND A
    CALL NZ,$4EF6
    JP $3171
