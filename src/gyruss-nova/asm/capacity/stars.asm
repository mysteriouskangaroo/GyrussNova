; Regular combat08B3 enters here. Chance0C04 first clears all36 decorative
; parked views through5323/566B/07DD, then enters STAR_LIVE at9EB7.
; Travel keeps native3804/3831; regular death keeps native particles.
; Original main RAM; foreground stack is9800, native NMI stack grows fromA000.
; Code9EB0..9F17 is below the NMI stack; fixtures use9FA0 above density DATA.
    ASSERT $ == CAP_STAR_FRAME
    LD A,($9000)
    INC A
    JP NZ,$3804 ; Preserve the complete native ship-death particle behavior.
STAR_LIVE:
    ASSERT $ == $9EB7
    ; Both playable paths join here. Regular death takes the branch above.
    CALL $0EBB
    LD A,($922E)
    CP 16
    JR NC,STAR_ZERO ; Population alone can suppress all optional stars.
    LD C,A
    LD HL,$9330
    LD DE,16
    LD B,CAP_BULLET_COUNT
STAR_COUNT_SHOTS:
    LD A,(HL)
    INC A
    JR NZ,STAR_NEXT_SHOT
    INC C
STAR_NEXT_SHOT:
    ADD HL,DE
    DJNZ STAR_COUNT_SHOTS
    ; max(0,19-pressure) >> 2 equals max(0,4-floor(pressure/4)).
    LD A,19
    SUB C
    JR NC,STAR_DIVIDE
STAR_ZERO:
    XOR A
STAR_DIVIDE:
    SRL A
    SRL A
STAR_QUOTA_READY:
    LD (CAP_STAR_QUOTA),A
    PUSH AF
    CALL $38EF ; Native selected shared-bank IX and eight-star IY base.
    POP AF
    LD B,A
    AND A
    JR Z,STAR_CLEAR_HIDDEN
    LD H,$FD
    LD C,$C0 ; Native respawn radius192..255, not the pressure-counter remainder.
    CALL $3A37 ; Native movement/color/RNG only for visible positions.
STAR_CLEAR_HIDDEN:
    ; 38EF gives IX and IY identical low bytes (38 + 4*quota
    ; after 3A37). B is zero on both paths. Walk the selected
    ; shared bank in HL and mirror the low byte on local page 99.
    PUSH IX
    POP HL
    LD D,$99
STAR_CLEAR_PAIR:
    XOR A
    LD E,L
    LD (DE),A
    LD (HL),A
    LD A,L
    ADD A,32
    LD L,A
    LD (HL),B
    SUB 28 ; next first piece, four bytes from the last
    LD L,A
    CP $58
    JR NZ,STAR_CLEAR_PAIR
    LD DE,4
    XOR A
    LD HL,$9918 ; Retired original enemy-shot views: decorative during live play.
    JP $3C52 ; Clear the eight old views in pairs.
    ASSERT $ <= $9F18
