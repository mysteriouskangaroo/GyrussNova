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
; Test the blocking asteroid with the incoming bounds before adjusting
; single shots. Only a live (FF) asteroid absorbs the volley.
    LD A,($9E20)
    INC A
    JR NZ,PARKED_SHOT_RING
    LD A,($9E93)
    SUB H
    ADD A,D
    CP E
    JR NC,PARKED_SHOT_RING
    LD A,($9E90)
    SUB L
    ADD A,15
    CP 21
    JR NC,PARKED_SHOT_RING
    LD A,$F0 ; CP left NZ on every value below 21. Retire only the shot.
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
; At the native radii 240/216/192, different bearings can project to
; the same pixel (8/6/4 steps). Allow two more steps for a moving target
; between alternate collision passes and pixel rounding. Even the widest
; single-shot window stays below half the 21-step identity spacing.
PARKED_SHOT_INNER:
    LD A,10
    EXX
    LD HL,$90B0
    LD IY,$9860
    JR PARKED_SHOT_SCAN
PARKED_SHOT_MIDDLE:
    LD A,8
    EXX
    LD HL,$9170
    LD IY,$9890
    JR PARKED_SHOT_SCAN
PARKED_SHOT_OUTER:
    LD A,6
    EXX
    LD HL,$9230
    LD IY,$98C0
PARKED_SHOT_SCAN:
    EXX
    LD BC,4
    BIT 0,E ; Single E=7, paired E=16. Paired volleys keep their two rays.
    JR Z,PARKED_SHOT_READY
    LD D,A
    ADD A,A
    INC A
    LD E,A
PARKED_SHOT_READY:
    EXX
    LD DE,16
    LD B,12
    JP $5B9E
    ASSERT $ == $5B53
