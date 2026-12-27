; Both real and virtual entries use the same loop vector selector.
ENTRY_FORECAST_MOTION:
    JP $4F16 ; Native geometric ticks: speed never changes the predicted path.
    ASSERT $ == PROG_INIT
    XOR A
    LD ($9B2D),A
    LD B,8
    CALL $4F70
    JP CAP_LOAD_PROFILE
    ASSERT $ == $3355
RANK_COLORS:
    DB 14,13,15,0,1 ; Fifth through first, indexed by the descending row count.
    ASSERT $ == $335A
NOVA_LOOP_FIRE_QUARTER:
    JP PROG_FIRE_GATE
    ASSERT $ == $335D
; One lifetime per queued preview. Eligibility uses the actual unappeared count;
; no route-duration prediction, pending-delay sentinel or rapid-clear override.
ENTRY_QUEUE_TIMER:
    XOR A
    LD ($9B2C),A
    RET
    ASSERT $ == $3362
