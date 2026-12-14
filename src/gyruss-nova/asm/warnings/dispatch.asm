; Owned $549E-$54B9; source-defined warning implementation.
; Fixed virtual reference phase; real chance movement keeps native9400.
ENTRY_FORECAST_PHASE:
    LD A,1 ; Native entry wait reaches0; state1 starts2x, then1x.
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
