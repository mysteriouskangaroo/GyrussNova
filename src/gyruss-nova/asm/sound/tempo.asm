; Sound Z80, gyrussk.1a. Sparse replacement spans in address order.
; Each span is checked against the local input before packaging.
    ORG $0050
    JP DECODE_OPENING

    DISP $0164
; Same nine channel records, same update order. The end-of-song handler
; discards its immediate return address, so keep the stack clear at CALL.
    LD IX,$6008
NEXT_CHANNEL:
    ; The planet tune continues into the bonus. Only double its opening,
    ; while the $15 approach sweep owns effect slot 1 (cleared by $FF).
    ; Results ($2A) run double throughout. Other music takes one tick.
    LD A,($6004)
    CP 6
    JR Z,DOUBLE_TICK
    CP 5
    JR NZ,NORMAL_TICK
    LD A,($6000)
    CP $15
    JR NZ,NORMAL_TICK
DOUBLE_TICK:
    CALL $0281
NORMAL_TICK:
    CALL $0281
    LD DE,12
    ADD IX,DE
    PUSH IX
    POP HL
    LD A,L
    CP $74
    JR NZ,NEXT_CHANNEL
    JP $00FD

; The effect dispatcher consumes a nonzero return as completion.
; Preserve the original initialization and never step a finished effect.
WARP_SWEEP:
    ; FF clears both slots before either warp, so $05 owns slot 1.
    ; Its initialized byte is 2 for a new credit and 1 otherwise.
    LD A,($6001)
    DEC A
    JR NZ,SINGLE_SWEEP
    CALL $0606
    OR A
    RET NZ
SINGLE_SWEEP:
    JP $0606
PLANET_SWEEP:
    CALL $0AA0
    OR A
    RET NZ
    JP $0AA0
    ASSERT $ <= $01A6
    DEFS $01A6-$,0
    ENT

    DISP $01BF
    JP INIT_EFFECT
    ENT

    ; Replace LD HL,$0100 at the end of a song. The existing store at
    ; $039F writes both the selection and the initialized flag.
    DISP $039C
    CALL NEXT_SONG
    ENT

    ; Copy the same nine song pointers into 12-byte records. Source HL
    ; and destination DE come from $0455. All destinations stay on page 60.
    DISP $0470
    LD B,9
COPY_TRACK:
    LD A,(HL)
    LD (DE),A
    INC HL
    INC DE
    LD A,(HL)
    LD (DE),A
    INC HL
    LD A,E
    ADD A,11
    LD E,A
    DJNZ COPY_TRACK
    JR $04A4

DECODE_OPENING:
    CP $2B
    JP C,$0053
    RET NZ
    ; The preceding FF cleared both slots. Mark the first as uninitialized.
    LD HL,$002B
    LD ($6000),HL
    RET
INIT_EFFECT:
    LD HL,$0BB8
    CP $2B
    JP NZ,$01C2 ; Original dispatcher for every other effect.
    CALL $05E3
    ; Restore the normal warp priority and stop-command identity. The
    ; original dispatcher clears both bytes on replacement or completion.
    LD HL,$0205
    LD ($6000),HL
    RET
    ASSERT $ <= $04A4
    DEFS $04A4-$,0
    ENT
    DISP $0C0A
    DW WARP_SWEEP
    ENT
    DISP $0C2A
    DW PLANET_SWEEP
    ENT

    ; Let both opening phrases and their final rest play. The first
    ; channel reaches $0DBE just before the original tempo change.
    ; Use the native end opcode, then reuse the displaced melody bytes.
    DISP $0DBE
    DB $0F
NEXT_SONG:
    LD A,($6004)
    DEC A                  ; $25 selects song 1.
    LD HL,$0100            ; Other songs finish in the original idle state.
    RET NZ
    LD HL,$0002            ; Initialize song 2 ($26) on the next sound tick.
    RET
    ASSERT $ == $0DCB
    ENT
