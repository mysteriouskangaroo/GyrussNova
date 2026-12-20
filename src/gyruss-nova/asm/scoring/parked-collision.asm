; All six single/paired callers use this selector. Asteroids absorb a volley
; before parked/routed enemies, without changing asteroid state or awarding
; points. Existing paired-volley consumption clears both projectile pieces.
;23B0 renders each parked
; ring at native radius+9476, so select its identity pool in that same moving
; coordinate system. Fixed235/211/187 bands alone miss visibly aligned targets.
; Keep H=shot bearing, L=RAW shot radius and DE=single/paired angular bounds:
; a parked miss continues through5B53/5B66 to routed-target collision, whose
; radial sweep needs the original L. Shots move5 and the ring can move1 in the
; opposite direction per frame. Alternating checks can therefore cross12 units:
; use[-6,+6], not the old[-5,+5]. No extra targets or per-frame scan.
    ASSERT $ == $5AE6
    LD L,A
    CALL ASTEROID_SHOT_BLOCK
    JR NC,PARKED_SHOT_RING
    LD A,$F0 ; Native hit return: retire the shot, never the asteroid.
    OR A
    RET
PARKED_SHOT_RING:
    LD A,($9476)
    NEG
    ADD A,L ; A=shot radius minus the displayed ring displacement.
    SUB $EA
    CP 13
    JR C,PARKED_SHOT_INNER ; Native first twelve parked identities.
    ADD A,24
    CP 13
    JR C,PARKED_SHOT_MIDDLE ; Native middle twelve.
    ADD A,24
    CP 13
    JR C,PARKED_SHOT_OUTER ; Native outer twelve.
    XOR A
    RET
; Constant-time one-object test; preserves both register banks and IX/IY.
; Only FF is visible/live. CCF makes every inactive return explicitly NC.
; Same single/paired angular bounds and player-shot radial sweep as movers.
ASTEROID_SHOT_BLOCK:
    LD A,($9E20)
    CP $FF
    CCF
    RET NC
    LD A,($9E93)
    SUB H
    ADD A,D
    CP E
    RET NC
    LD A,($9E90)
    SUB L
    ADD A,15
    CP 21
    RET ; Carry means the asteroid absorbed the volley.

; Equivalent native ring setup, with the stride/count tail shared. This and
; the retired5B00 selector provide space without another ROM/RAM allocation.
PARKED_SHOT_INNER:
    LD BC,4
    EXX
    LD HL,$90B0
    LD IY,$9860
    JR PARKED_SHOT_SCAN
PARKED_SHOT_MIDDLE:
    LD BC,4
    EXX
    LD HL,$9170
    LD IY,$9890
    JR PARKED_SHOT_SCAN
PARKED_SHOT_OUTER:
    LD BC,4
    EXX
    LD HL,$9230
    LD IY,$98C0
PARKED_SHOT_SCAN:
    LD DE,16
    LD B,12
    JP $5B9E
    DEFS $5B53-$,0
    ASSERT $ == $5B53
