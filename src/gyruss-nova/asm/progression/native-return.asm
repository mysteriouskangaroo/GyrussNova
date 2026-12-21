    ; Native frames use the same phase for shooting, art and steering.
    ; Skip straight to motion if none of those jobs can be due. Art
    ; must still run before shooting here, unlike regular entry.
    LD B,A
    AND 3
    JP NZ,$4F16
    BIT 2,B
    CALL Z,NOVA_DEFAULT_ART
    CALL $2BB3
    CALL $4F16
