; Reclaim ASCII staff-credit metadata1EA0..1F1B, not executable native code,
; route data or on-screen text (the game uses encoded glyph records).
; The source-built ROM retains its full native additive/XOR integrity checks.
    ASSERT $ == $1EA0
FORMATION_LAUNCH_SPACING:
    PUSH BC
    PUSH HL
    LD A,($9609) ; Overall zero-based board, including chance boards.
    LD B,$FF
SPACING_PAIR:
    INC B
    SUB 48 ; Two loops per packed byte; at most six bounded iterations.
    JR NC,SPACING_PAIR
    ADD A,48
    LD C,A ; Board within this loop pair:0..47.
    LD A,B
    LD HL,$9F96 ; Density table9F1A +124; six formerly padding bytes.
    RST $08
    LD B,A
    LD A,C
    CP 24
    LD A,B
    JR C,SPACING_LOOP
    RRCA
    RRCA
    RRCA
    RRCA
SPACING_LOOP:
    AND 15 ; Low two bits regular, next two chance.
    LD B,A
    LD A,($91AE)
    AND A
    LD A,B
    JR Z,SPACING_KIND
    RRCA
    RRCA
SPACING_KIND:
    AND 3
    LD B,A
    POP HL
    LD A,(HL) ; Return the original wait unchanged at100%.
    JR Z,SPACING_DONE
    LD C,A
    LD A,3
    SUB B ; Codes1/2/3 select two/one/zero shifts of the native wait.
    LD B,A
    LD A,C
    JR Z,SPACING_ADD
SPACING_SHIFT:
    SRL C
    DJNZ SPACING_SHIFT
SPACING_ADD:
    ADD A,C ; floor(wait*1.25), floor(wait*1.5), or exactly wait*2.
    JR NC,SPACING_DONE
    LD A,255 ; Never wrap a long wait to an immediate/short launch.
SPACING_DONE:
    POP BC
    RET
    ASSERT $ == $1EE5
    INCLUDE "../warnings/schedule.asm"
    ASSERT $ <= $1F1C
    DEFS $1F1C-$,0
