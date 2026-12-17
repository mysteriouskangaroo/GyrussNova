; Owned56D0..56FC, formerly the copied45-byte radius lookup. Native source
; E000 remains authoritative; no main-CPU consumer needs that whole copy now.
ENTRY_OUTER_GATE:
    LD A,(IY+0)
    SUB $28 ; Native player collision orbit5921: radius111px.
    CP 5 ; Accept parameters40..44; reject both earlier approach and radiusFF.
    CCF
    RET C
    LD E,108 ; Center the marker within the sampled111..105px crossing band.
    JP ENTRY_PROJECT_RADIUS
    ASSERT $ == $56DE
ENTRY_WARNING_CANCEL:
    CALL ENTRY_WARNING_RESET ; Only cancelled cues need the extra call.
ENTRY_WARNING_DRAIN:
    LD HL,$9543
    JP $5C22 ; Exactly one native FIFO drain at the original NMI tail.
    ASSERT $ == $56E7
ENTRY_WARNING_RESET:
    PUSH AF
    CALL ENTRY_WARNING_ERASE
    POP AF
    JP $048F ; Raw clear after erasure; cold0471 still skips unsafe pre-init reads.
ENTRY_WARNING_ERASE:
    LD A,($9B03)
    AND A
    RET Z
    LD B,A
    LD C,0
    JP $02A0 ; Shared tile loop; cancels regardless of current gameplay state.
    ASSERT $ <= $56FB
    DEFS $56FB-$,$00
