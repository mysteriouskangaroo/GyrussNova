; This space holds the multi-tick dispatcher in accelerated builds.
; The caller supplies the real frame. At native speed pose and shot
; phases coincide, so one dispatch serves all three regular callers.
; Low two bits disagree on 12/16 frames. Neither job can run then.
    ASSERT $ == $0BC8
SCHEDULE_SHOT_AND_POSE:
    LD B,A
    XOR (IX+15)
    LD C,A
    AND 3
    RET NZ
    LD A,C
    AND 12
    JR Z,SHOT_THEN_POSE
    CP 8
    JP Z,$2D8A ; 8 = pose only
    RET NC ; 12 = neither
    JP $2BC2 ; 4 = optional shot, B still holds the real frame
SHOT_THEN_POSE:
    CALL $2BC6 ; 0 = normal shot opportunity before the pose
    JP $2D8A
    ASSERT $ == $0BE4
