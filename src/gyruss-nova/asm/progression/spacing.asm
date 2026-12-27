; Reclaim ASCII staff-credit metadata1EA0..1F1B, not executable native code,
; route data or on-screen text (the game uses encoded glyph records).
; The source-built ROM retains its full native additive/XOR integrity checks.
    ASSERT $ == $1EA0
FORMATION_LAUNCH_SPACING:
    PUSH BC
    CALL SPACING_RESOLVE
    JR SPACING_RESTORE
    ASSERT $ == $1EA6
; Primary C already contains the group selector. Read each wait directly
; and leave both BC and the route pointer intact. Only secondary launches
; need the full stage lookup above. POP BC preserves the selector flags.
SPACING_MEMBER:
    LD A,C
    AND A
    JP M,FORMATION_LAUNCH_SPACING
    JR SPACING_APPLY
SPACING_RESTORE:
    POP BC
SPACING_APPLY:
    JR Z,SPACING_NATIVE
    CP 2
    LD A,(HL)
    JR Z,SPACING_HALF
    JR NC,SPACING_ADD
    SRL A
SPACING_HALF:
    SRL A
SPACING_ADD:
    ADD A,(HL)
    RET NC
    SBC A,A ; Saturate even for the longest secondary delays.
    RET
SPACING_NATIVE:
    LD A,(HL)
    RET
    DEFS $1EC2-$,0
    ASSERT $ == $1EC2
SPACING_RESOLVE:
    PUSH HL
    CALL $0DDB ; TUNING_STAGE, including player-local counter rollover.
    LD HL,$9F95
SPACING_PAIR:
    INC L
    SUB 48
    JR NC,SPACING_PAIR
    CP $E8 ; Underflow remainder is board within pair minus 48.
    LD A,(HL)
    JR C,SPACING_LOOP
    RRCA
    RRCA
    RRCA
    RRCA
SPACING_LOOP:
    LD B,A
    LD A,($91AE)
    AND A
    LD A,B
    JR Z,SPACING_KIND
    RRCA
    RRCA
SPACING_KIND:
    AND 3
    POP HL
    RET
    ASSERT $ == $1EE5
    INCLUDE "../warnings/schedule.asm"
    ASSERT $ <= $1F19
    DEFS $1F19-$,0
