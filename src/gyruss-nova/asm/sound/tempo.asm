; Sound Z80, gyrussk.1a. Sparse replacement spans in address order.
; Each span is checked against the local input before packaging.
    ORG $0164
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
    CALL $0606
    OR A
    RET NZ
    JP $0606
PLANET_SWEEP:
    CALL $0AA0
    OR A
    RET NZ
    JP $0AA0
    ASSERT $ <= $01A6
    DEFS $01A6-$,0
    ; Append the two pointers without padding the intervening sound code.
    DISP $0C0A
    DW WARP_SWEEP
    ENT
    DISP $0C2A
    DW PLANET_SWEEP
    ENT
