    ; Scaled movement has a virtual pose/steering frame. Its phase
    ; cannot rule out a shot on the final tick of the real frame.
    AND 7
    PUSH AF
    CALL Z,NOVA_DEFAULT_ART
    CALL $2BB3
    CALL $4F16
    POP AF
    AND 3
    RET NZ
