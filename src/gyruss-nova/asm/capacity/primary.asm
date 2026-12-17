; Native ten + three separate, fully native ordinary attacker records.
    ASSERT $ == $2339
    XOR A
    LD ($922E),A
    LD IX,$9010
    LD IY,$9810
    LD B,9
    CALL CAP_UPDATE_RANGE
    LD A,($915E)
    AND A
    CALL Z,$2518 ; The tenth slot remains owned by the asteroid when active.
    LD IX,$9E00
    LD IY,$9E80
    LD B,3
CAP_UPDATE_RANGE:
    PUSH BC
    CALL $2518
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
    LD A,3
    CALL CAP_LOAD_PAGE ; This final page stays resident at A600..A6FF.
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
