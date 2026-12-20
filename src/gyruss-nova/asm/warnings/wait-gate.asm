; Owned $565A-$5675; source-defined warning implementation.
ENTRY_CLOCK_GATE:
    CALL $02E5 ; Shared mode/player/state eligibility.
    JP NC,$56E7 ; Cancel pending state before any respawn or stage changes.
    JP $559E ; Penultimate appearance admits publication, independent of slot barrier.
    DEFS $5666-$,$00
; A=index0..23. Preserve C=random selector, D=index and E=catalog ID.
ENTRY_SELECT_PROFILE:
    LD HL,$03F8
    RST $08
    RET ; One geometric profile: speed changes time, never the route shape.
    ASSERT $ == $566B
BONUS_STAR_CLEAR_SETUP:
    LD HL,$9860 ; Only parked-view radii; all36 identities remain untouched.
    LD DE,4
    JP $07DD
    DEFS $5676-$,$00
