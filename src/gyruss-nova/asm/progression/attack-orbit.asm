; Keep the shape byte in IX+7 separate from the countdown in IX+8.
; All members of the group share the distance. Paint once per frame.
    LD A,(IX+8)
    CALL SPINNER_COUNTDOWN
    JR Z,$474F
    LD A,(IX+7)
    DEC A
    DEC B
    JR Z,ORBIT_MOVE
    ADD A,A
ORBIT_MOVE:
    ADD A,(IY+3)
    LD (IY+3),A
    CALL ORBIT_ART
    LD A,(IX+8)
    LD B,$FC
    CP 12
    JR NC,ORBIT_COLOR
    LD B,$FE
ORBIT_COLOR:
    LD A,(IY+2)
    ADD A,B
    LD (IY+2),A
    LD (IY+6),A
    RET
ORBIT_ART:
    LD A,(IX+9)
    DEC A
    JP NZ,$304B
    JP $47D0 ; Same original bonus-availability test as departure.
    DEFS $474E-$,0
    DB $CF ; Preserve sum $4683..$4782 used by state update $427A.
