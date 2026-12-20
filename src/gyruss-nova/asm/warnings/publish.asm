; Owned $1136-$114E. NMI-only queue preparation cannot race the native dispatcher.
ENTRY_NMI_DISPATCH:
    CALL $004F
    CALL $5552 ; Visible-warning lifetime only. Never gates formation release.
    CALL $565A ; Eligibility plus deferred forecast publication.
    JP $0280
    DEFS $1146-$,0
ENTRY_QUEUE_LOOKUP:
    LD B,A
    LD HL,$960D
    INC (HL)
    PUSH HL
    JP $0410
    ASSERT $ == $114F
