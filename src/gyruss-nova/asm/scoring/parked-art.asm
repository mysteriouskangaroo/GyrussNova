; Native parked-enemy art. Low-three-bit XOR is exactly the old phase test.
; Caller23FA needs BC preserved; skip stack work on seven of eight phases.
; C and B were dead on the old mismatch return. Both are restored here.
    ASSERT $ == $30DB
    LD A,C ; Caller supplies the unchanged frame, cached once for all36 slots.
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
    LD D,(HL)
    BIT 7,B
    JR Z,PARKED_COLOR
    LD A,D
    XOR $C0
    LD D,A
PARKED_COLOR:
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
