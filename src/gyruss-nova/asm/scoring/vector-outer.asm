; Retired pointer rows20/21, formerly boot-only vector continuation.
; Special chance art overwrites its entire glyph/color output. Intermediate
; state1 paints are superseded before the renderer consumes the frame.
; EXTRA is boolean0/1. Only1==state1 returns: final and transition ticks paint.
; Normal art bypasses this helper, retaining its native eight-phase cadence.
    ASSERT $ == $51F2
    ASSERT $ == SPEED_CHANCE_RENDER
    JP Z,$2D81 ; Even batches on unmixed stages keep native fighter poses.
    LD A,(SPEED_EXTRA)
    CP (IX+10)
    RET Z
    CALL $4F3F ; Native normalized planet, also for randomized chance routes.
    JP $317C
    ASSERT $ == $5202
