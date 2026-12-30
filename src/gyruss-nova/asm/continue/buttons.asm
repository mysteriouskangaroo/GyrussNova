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
    CALL START_EDGES
    LD HL,$103C ; Ten seconds, first tick still ahead of us.
    LD ($97C9),HL
    ; Replace the pending combat FIFO with one stop-all command. The
    ; normal NMI drain delivers it before any new coin or resume sounds.
    LD HL,$0001 ; count=1 at $9543, command=$00 at $9544
    LD ($9543),HL
    RET
