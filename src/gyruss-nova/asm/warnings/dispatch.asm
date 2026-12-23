; Owned $549E-$54B9; source-defined warning implementation.
; Virtual phase0 matches the independent four-phase clock proof.
; Real chance movement retains the native9400 frame counter.
ENTRY_FORECAST_PHASE:
    XOR A
    NOP ; Preserve the owned instruction span; first virtual update is phase1.
    LD ($9B0A),A
    LD A,64
    LD ($9B0F),A
    JP ENTRY_FORECAST_TICK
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
    JP $4538 ; Select the combat or bonus table once per published warning.
    DEFS $54BA-$,$00
    DEFS $54BA-$,$00
