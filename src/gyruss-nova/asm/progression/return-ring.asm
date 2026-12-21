; State 6. The same slot phase drives drawing (mod 8) and steering
; (mod 4). Sample once, before firing and movement, as in the native handler.
    ASSERT $ == $275B
RETURN_RING:
    LD A,($9400)
    XOR (IX+15)
    AND 7
    PUSH AF
    CALL Z,NOVA_DEFAULT_ART
    CALL $2BB3
    CALL $4F16
    POP AF
    AND 3
    RET NZ
; Save the actual destination across the bearing calculation. 4001 returns
; the angle in A and also writes actor +04. Neither oscillator changes here.
    LD HL,($9475)
    LD A,(IX+12)
    ADD A,L
    LD L,H
    LD H,A
    LD A,(IX+13)
    ADD A,L
    LD L,A
    PUSH HL
    CALL $4001
    LD (IX+1),A
    POP DE
    LD A,(IY+0)
    SUB E
    ADD A,6
    CP 13
    RET NC
    LD A,(IY+3)
    SUB D
    ADD A,6
    CP 13
    RET NC
    LD (IY+0),E
    LD (IY+3),D
    LD (IX+1),$40
; Reuse id*4 for the parked view. The last byte touched in each 16-byte
; record is +13. The control bytes interleaved at +14 remain untouched.
    LD A,(IX+9)
    LD C,A
    LD L,A
    LD H,0
    ADD HL,HL
    ADD HL,HL
    PUSH HL
    ADD HL,HL
    ADD HL,HL
    LD DE,$90B0
    ADD HL,DE
    LD (HL),$FF
    INC L
    LD (HL),$40
    LD A,L
    ADD A,8
    LD L,A
    LD (HL),C
    INC L
    INC L
    INC L
    LD A,(IX+12)
    LD (HL),A
    INC L
    LD A,(IX+13)
    LD (HL),A
    POP HL
    LD DE,$9860
    ADD HL,DE
    EX DE,HL
    PUSH IY
    POP HL
    LD BC,4
    LDIR
    LD (IX+0),0
    LD (IY+0),0
    RET
    DEFS $27E0-$,0
; Two regular return ticks. Only a first-tick steering phase could land
; the enemy, change direction or paint. Leave those cases to the full loop.
    ASSERT $ == $27E0
RETURN_PAIR:
    LD A,B
    CP 2
    JP NZ,ACTOR_LOOP
    LD A,(IX+15)
    XOR C
    AND 3
    JP Z,ACTOR_LOOP
    PUSH BC
    CALL $4F16
    POP BC
    INC C
    LD A,C
    LD ($9400),A
    CALL RETURN_RING
    JP SPEED_RESTORE
    ASSERT $ == $27FF
; Preserve the native count and route pointer. Cache only the spacing
; selector in C, which is private to the release loop at 3567.
RELEASE_GROUP:
    CALL $50C2
    PUSH AF
    CALL $1EC2 ; SPACING_RESOLVE, in chip 1
    LD C,A
    POP AF
    RET
    DEFS $280A-$,0
