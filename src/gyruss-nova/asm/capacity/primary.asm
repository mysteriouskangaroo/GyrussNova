; Native ten + two separate ordinary attackers;9E20 is dedicated to the asteroid.
    ASSERT $ == $2339
    INCLUDE "../progression/frame-policy.asm"
    XOR A
    LD ($922E),A
    LD (SPEED_EXTRA),A ; One reset before the whole batch, including empty pools.
    LD IX,$9010
    LD IY,$9810
    LD B,10
    ; When no private attackers are compiled, tail-call the native ten.
    DB CAP_RANGE_CALL
    DW CAP_UPDATE_RANGE
    DEFS $2354-$,0 ; Same fixed private-dispatch address; asteroid is never dispatched here.
    LD IX,$9E00
    LD IY,$9E80
    LD B,CAP_PRIVATE_COUNT
CAP_UPDATE_RANGE:
    PUSH BC
    CALL CAP_ACTOR_UPDATE ; Build selects the all-native or general movement path.
    LD DE,16
    ADD IX,DE
    LD E,8
    ADD IY,DE
    POP BC
    DJNZ CAP_UPDATE_RANGE
    RET
    DEFS $2370-$,0
; Executed after native shared-RAM clear, before enabling main NMI.
CAP_BOOT:
    LD A,1
    CALL CAP_LOAD_PAGE
    LD DE,$9A00
    LD BC,256
    LDIR
    LD A,2
    CALL CAP_LOAD_PAGE
    LD DE,$9B68
    LD BC,152
    LDIR
    LD DE,CAP_STAR_FRAME
    LD BC,104 ; Remaining page2 bytes: adaptive combat-star helper.
    LDIR
    CALL CAP_BOOT_EXTRA ; Page4 data first, then final resident page3.
    NOP
    NOP ; Preserve CAP_LOAD_PAGE and the native23B0 successor addresses.
    CALL PROG_INIT ; Initialize controls and invalidate cached scaled vectors.
    LD HL,$8000 ; Replay4A04's displaced color-RAM pointer load.
    JP $4A07 ; Native startup continuation.
CAP_LOAD_PAGE:
    ASSERT $ == $23A0
    LD ($A7F6),A
CAP_BOOT_WAIT:
    LD A,($A7F6)
    AND A
    LD ($C000),A ; Continue servicing the real board's watchdog while waiting.
    JR NZ,CAP_BOOT_WAIT
    LD HL,$A600
    RET
    DEFS $23B0-$,0
    ASSERT $ == $23B0
