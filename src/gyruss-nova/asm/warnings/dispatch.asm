; Owned $549E-$54B9; source-defined warning implementation.
ENTRY_CENTER_PROFILE:
    ; Paired arrows need enough space to avoid pushing a tile off the ship.
    LD DE,$BB13 ; Neptune tick 32 and Saturn bonus tick 51, both at 19px.
    RET Z
    ; Of the single streams only High Curl has a negative offset.
    ; Reflection affects the displayed direction, never this choice.
    LD DE,$CB10 ; High Curl: parameter <=202, 16px at tick 28
    BIT 7,L
    RET NZ
    LD DE,$D00F ; 15px at tick 17 for Mars, tick 25 for Low Curl
    RET
    DEFS $54AC-$,$00
ENTRY_NATIVE_CROSS_PROFILE:
LIFE_SPARES:
    LD A,($9600)
    AND A
    RET Z
    DEC A ; Clamp total0 rather than displaying255 after game over.
    RET
    ASSERT $ == $54B3
ENTRY_EMANATION_INDEX:
    LD A,L
    AND 7
    ADD A,H
    CALL $4538 ; The source catalog chooses the bank even on mixed stages.
    RET C
    ADD A,16
    RET
    ASSERT $ == $54BE
