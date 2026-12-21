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
    LD HL,$9330
    LD DE,16
    LD B,CAP_BULLET_COUNT
    LD A,($922E) ; Prior completed moving-object count, including extras/specials.
    CP 16
    JR NC,STAR_ZERO ; Even an empty shot pool cannot raise the quota.
    LD C,A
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
    LD A,8
    LD HL,CAP_STAR_QUOTA
    SUB (HL)
    LD B,A
    LD DE,4
    XOR A
STAR_CLEAR_PAIR:
    LD (IY+0),A
    LD (IX+0),A
    LD (IX+32),A
    ADD IY,DE
    ADD IX,DE
    DJNZ STAR_CLEAR_PAIR
    LD HL,$9918 ; Retired original enemy-shot views: decorative during live play.
    LD B,8
STAR_CLEAR_IDLE_VIEWS:
    LD (HL),A
    ADD HL,DE
    DJNZ STAR_CLEAR_IDLE_VIEWS
    RET
    ASSERT $ <= $9F18
