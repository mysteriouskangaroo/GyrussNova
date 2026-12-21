    ; Fetch both bytes at once. Only the final tick can enter the
    ; real-frame schedule, regardless of the current virtual art phase.
    ASSERT SPEED_EXTRA == SPEED_REAL+1
    LD HL,(SPEED_REAL)
    LD A,H
    AND A
    RET NZ
    LD A,L
    JP $2BB6
