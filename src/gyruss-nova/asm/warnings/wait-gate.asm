; Owned $565A-$5675; source-defined warning implementation.
ENTRY_CLOCK_GATE:
    CALL $02E5 ; Shared mode/player/state eligibility.
    JP NC,$56E7 ; Cancel pending state before any respawn or stage changes.
    JP $5552
    DEFS $5666-$,$00
ENTRY_BIN_NIBBLE:
    JR Z,ENTRY_BIN_SCALE
    RRCA
    RRCA
    RRCA
    RRCA
ENTRY_BIN_SCALE:
    AND $0F
    RLCA
    RLCA
    RLCA
    LD B,A
    JP $54AC
    DEFS $5676-$,$00
