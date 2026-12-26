; Reclaim ASCII staff-credit metadata1EA0..1F1B, not executable native code,
; route data or on-screen text (the game uses encoded glyph records).
; The source-built ROM retains its full native additive/XOR integrity checks.
    ASSERT $ == $1EA0
FORMATION_LAUNCH_SPACING:
    PUSH BC
    CALL SPACING_RESOLVE
    JR SPACING_APPLY
    ASSERT $ == $1EA6
; Primary releases restore C from the loop stack for every member.
; The independent secondary path at 53F5 supplies 80 and has no batch.
SPACING_MEMBER:
    LD A,C
    AND A
    JP M,FORMATION_LAUNCH_SPACING
    PUSH BC
SPACING_APPLY:
    LD B,A
    LD A,(HL)
    JR Z,SPACING_DONE
    LD C,A
    LD A,3
    SUB B
    LD B,A
    LD A,C
    JR Z,SPACING_ADD
SPACING_SHIFT:
    SRL C
    DJNZ SPACING_SHIFT
SPACING_ADD:
    ADD A,C
    JR NC,SPACING_DONE
    SBC A,A ; Saturate at FF.
SPACING_DONE:
    POP BC
    RET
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
