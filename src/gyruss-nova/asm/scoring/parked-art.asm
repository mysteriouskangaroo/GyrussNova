; Native parked-enemy art. Low-three-bit XOR is exactly the old phase test.
; Caller $23F8 needs BC preserved; skip stack work on seven of eight phases.
; B and C now hold the shared bearing and radius offsets.
    ASSERT $ == $30DB
    LD A,($9400)
    XOR (IX+15)
    AND 7
    RET NZ
    ASSERT $ == $30E4
    PUSH BC
    LD A,(IY+3)
    ADD A,8
    LD B,A
    RLCA
    RLCA
    RLCA
    RLCA
    AND 7
    LD D,A
    ADD A,A
    ADD A,D
    ADD A,$31
    LD L,A
    LD H,$3D
    LD A,(HL) ; Exact3D31+3*heading lookup; maximum3D46.
    LD (IY+1),A
    INC HL
    INC HL
    LD A,(HL)
    BIT 7,B
    JR Z,PARKED_COLOR
    XOR $C0
PARKED_COLOR:
    CALL ARMOR_COLOR
    LD (IY+2),A
    POP BC
    RET
    ASSERT $ == $310E
ARMOR_PARKED_HIT:
    CALL ARMOR_HIT
    RET NC
    ; Every armored attribute has low nibble D. Subtracting 6..9
    ; leaves a nonzero native tint and sets carry for the score gate.
    ADD A,(IY+2)
    LD (IY+2),A
    LD A,$F0
    RET
    ASSERT $ == $311B
