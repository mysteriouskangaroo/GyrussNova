; Native parked-enemy art. Low-three-bit XOR is exactly the old phase test.
; Caller $23F8 needs BC preserved; skip stack work on seven of eight phases.
; B and C now hold the shared bearing and radius offsets.
    ASSERT $ == $30DB
    LD A,($9400)
    XOR (IX+15)
    AND 7
    RET NZ
    PUSH BC
    LD A,(IX+9)
    RRCA
    RRCA
    AND $0F
    LD C,A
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
    LD D,A
    LD H,$32
    LD L,C
    INC L ; Exact3201+((id>>2)&15), no page carry possible.
    LD A,(HL)
    ADD A,D
    LD (IY+2),A
    POP BC
    RET
    DEFS $311B-$,0 ; Unreachable after RET; keep all native successors fixed.
    ASSERT $ == $311B
