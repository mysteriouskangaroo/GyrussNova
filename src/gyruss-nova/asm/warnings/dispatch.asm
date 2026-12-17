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
ENTRY_BIN_BIAS:
    LD A,($9B05)
    AND 4
    OR B
    LD B,A
    LD A,C
    AND $80
    OR B
    JP $027B
    DEFS $54BA-$,$00
