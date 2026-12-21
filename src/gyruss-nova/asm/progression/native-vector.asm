; Every movement clock in this build is 100%. No scaled subticks are needed.
; Keep A6BB as the single-step entry for FE states and direct actor callers.
    XOR A
    LD (SPEED_EXTRA),A
    JP $0BEC
    DEFS $A6C8-$,0
    ASSERT $ == $A6C8
; Regular entry only. Mirror the original 4F37 arithmetic: look up both
; fixed-point components once and perform two additions before each store.
; This preserves carries, wrapping and the final registers. 4EC5 still uses
; the existing diagnostic 4F37. Chance and autonomous motion use 4EDB.
    LD A,(IX+1)
    ADD A,4
    LD BC,$FFF0
    CP $40
    JR NC,ENTRY_VECTOR_OFFSET
    LD BC,$0030
ENTRY_VECTOR_OFFSET:
    RRCA
    RRCA
    AND $3E
    RST $18
    LD E,(HL)
    INC HL
    LD D,(HL)
    ADD HL,BC
    LD B,(HL)
    DEC HL
    LD C,(HL)
    LD L,(IX+2)
    LD H,(IY+3)
    ADD HL,DE
    ADD HL,DE
    LD (IY+3),H
    LD (IX+2),L
    LD L,(IX+3)
    LD H,(IY+0)
    ADD HL,BC
    ADD HL,BC
    LD (IY+0),H
    LD (IX+3),L
    RET
    ASSERT $ == $A700
