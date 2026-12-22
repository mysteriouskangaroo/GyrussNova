; Owned $55E4-$5621. Second gate and bounded native route forecast.
ENTRY_FOREGROUND_SECOND:
    CALL ENTRY_FORECAST
ENTRY_SECOND_LOCATION:
    LD ($9B1A),HL
    CALL $03A5
    CALL Z,ENTRY_SEPARATE_ORIGINS
    CALL ENTRY_ARROW_CODE
    LD ($9B23),A
ENTRY_FORECAST_READY:
    LD A,3
    LD ($9B0E),A
    JP $05F7
    ASSERT $ == $55FE
; Preserve the native clear-bonus sound. Appearance count already admits an early
; clear, so this event must never restart an already-visible warning lifetime.
ENTRY_CLEAR_CLOCK:
    JP $5D86
    ASSERT $ == $5601
    CALL $5D92 ; Results sound after drawing the chance total at $0C2A.
    JP $080B
ENTRY_FORECAST_TICK:
    LD A,(IX+7)
    AND A
    CALL Z,$26EF
    DEC (IX+7)
    CALL $3346
    CALL ENTRY_PROJECT
    JP NC,ENTRY_INNER_CELL
    LD HL,$9B0F
    DEC (HL)
    JP NZ,ENTRY_FORECAST_TICK
    ; Exhaustion is forbidden by exhaustive source-built entry tests.
    RET
    ASSERT $ <= $5622
    DEFS $5622-$,$00
