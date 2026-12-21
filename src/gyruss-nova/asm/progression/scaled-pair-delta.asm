; Scaled regular entry. Stack B is the tick selector. POP AF puts
; that selector in A without disturbing either packed component.
    PUSH BC
    CALL $1924
    POP AF
    JP $466D
