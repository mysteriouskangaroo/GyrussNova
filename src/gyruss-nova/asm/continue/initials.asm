; State 10. The native table setup zeroes $9415..19. Keep a single
; absolute deadline across all three letters and every back action.
INITIALS:
    LD A,$FC
    LD ($943B),A
    CALL $3831
    LD HL,($9415)
    LD A,H
    OR L
    JR NZ,NAME_TICK
    CALL $426C
    CALL NAME_BUTTONS ; Ignore Start and Fire already held on entry.
    LD HL,$3C60

NAME_TICK:
    DEC H
    JR NZ,NAME_TIME
    LD H,60
    LD A,L
    DEC A ; OR L cleared carry on the timer path. DEC H preserved it.
    DAA
    LD L,A
    JR Z,NAME_EXPIRE
NAME_TIME:
    LD ($9415),HL
    LD HL,$9415
    LD DE,$861B
    LD C,6
    CALL $077F
    CALL NAME_BUTTONS
    JR NZ,NAME_CONFIRM
    AND 12
    LD HL,$9417
    CP (HL)
    LD (HL),A
    INC HL ; preserve direction comparison
    LD B,24
    JR NZ,NAME_NEW
    DEC (HL)
    JR NZ,NAME_SHOW
    LD B,6
NAME_NEW:
    LD (HL),B ; A direction change always restarts the initial delay.
    AND A
    JR Z,NAME_SHOW
NAME_STEP:
    LD L,$1A ; H still points to the initials work page.
    LD B,27
    LD C,A
    LD A,(HL)
    CP 3
    JR Z,NAME_FIRST
    INC B
NAME_FIRST:
    DEC L
    LD A,(HL)
    BIT 2,C
    JR Z,NAME_DOWN
    INC A
    CP B
    JR C,NAME_STORE
    XOR A
    JR NAME_STORE
NAME_DOWN:
    AND A
    JR NZ,NAME_PREV
    LD A,B
NAME_PREV:
    DEC A
NAME_STORE:
    LD (HL),A
NAME_SHOW:
    CALL $5643
    LD (DE),A
    LD C,0
    CP $68
    JR NZ,NAME_NORMAL
    LD C,$20
NAME_NORMAL:
    RES 2,D
    LD A,($9400)
    AND 16
    JR Z,NAME_DIM
    LD A,14
NAME_DIM:
    OR C
    LD (DE),A
    RET
NAME_EXPIRE:
    LD HL,$941A
    LD (HL),1
    DEC L
    LD A,(HL)
    CP 27
    JR NZ,NAME_CONFIRM
    DEC (HL) ; On timeout the back arrow becomes a blank.
NAME_CONFIRM:
    CALL $5643
    LD HL,($9411)
    CP $68
    JR Z,NAME_BACK
    LD (DE),A
    LD (HL),A
    LD A,($9410)
    RES 2,D
    LD (DE),A
    SET 2,D
    RST $20
    INC HL
    LD A,($941A)
    DEC A
    JP Z,$54E6 ; last letter
    JR NAME_ADVANCE
NAME_BACK:
    LD A,$83
    LD (DE),A
    LD (HL),A
    RST $28
    DEC HL
    LD A,($941A)
    INC A
    JR NAME_ADVANCE
; Return the selected stick in A and NZ for a fresh Fire or Start press.
; The continue countdown is over. Reuse its seconds byte for the prior
; stick sample, adjacent to the Start history at $97CB. Sample both even
; when pressed together so a chord confirms only one letter.
NAME_BUTTONS:
    CALL $1720 ; Upright uses P1, cocktail uses the active side.
    LD C,A
    CALL $20D2 ; START_EDGES returns HL=$97CB and preserves C.
    DEC L
    LD B,A
    LD A,(HL)
    CPL
    LD (HL),C
    AND C
    AND $10
    OR B
    LD A,C
    RET
    ASSERT $ <= $0AE6
    DEFS $0AE6-$,0
    DB $20,$23,$00,$0F,$10,$0F,$FE ; Adjacent route data.
NAME_ADVANCE:
    LD ($941A),A
    LD ($9411),HL
    LD ($9413),DE
    XOR A
    LD ($9419),A
    CALL $5DAA
    JP NAME_SHOW
    ASSERT $ <= $0B03
    DEFS $0B03-$,0
