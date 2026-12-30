; Return the rising edges in A. The currently held levels must be
; sampled at entry to each screen, even if no credit is available.
START_EDGES:
    LD HL,$97CB
    LD A,(HL)
    CPL
    LD B,A
    LD A,($942E)
    LD (HL),A
    AND B
    AND $18
    RET
    ASSERT $ == $20E0
OFFER_INIT:
    ; BC=0 from the completed player save. Replace the combat backlog
    ; with one stop-all command before any new coin or resume sounds.
    INC C
    LD ($9543),BC ; count=1, command=$00
    CALL START_EDGES
    LD HL,$103C ; Ten seconds, first tick still ahead of us.
    LD ($97C9),HL
    LD A,$B4 ; Attract-mode timeout for the caller.
    RET
