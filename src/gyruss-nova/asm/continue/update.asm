; State 8 belongs to the player whose save was just written by $093F.
; Only the matching Start edge can turn into a purchase or cancellation.
OFFER_UPDATE:
    LD HL,($97C9)
    LD DE,$103C ; Initial offer or a fresh coin ($103D).
    OR A
    SBC HL,DE
    CALL NC,$3C6A ; Draw offer, score and active time on first entry.
    CALL OFFER_DRAW
    CALL $20D2
    LD B,A
    LD A,($9662)
    INC A
    RLCA
    RLCA
    RLCA ; P1 = $08, P2 = $10
    AND B
    JP NZ,OFFER_DECIDE
OFFER_TICK:
    LD HL,$97C9
    DEC (HL)
    RET NZ
    LD (HL),60
    INC L
    LD A,(HL)
    SUB 1
    DAA
    LD (HL),A
    RET NZ
OFFER_DECLINE:
    JP $427A
; Rebuild phase once, before the normal turn restore and first preview.
; The zero-based board (0..71) is authoritative across all three trips.
OFFER_PLANET:
    SUB 24
    JR NC,OFFER_PLANET
    ADD A,24
    LD (HL),A
    BIT 6,L ; $962B or $964B select the player's score display.
    JP Z,$0755
    JP $075F
