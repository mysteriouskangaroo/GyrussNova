; Owned $1136-$114E. NMI-only queue preparation cannot race the native dispatcher.
ENTRY_NMI_DISPATCH:
    CALL $004F
    LD A,($9B0E)
    CP 3
    JR NZ,ENTRY_DISPATCH_TICK
    CALL $03B8
ENTRY_DISPATCH_TICK:
    JP $0280
ENTRY_QUEUE_LOOKUP:
    LD B,A
    LD HL,$960D
    INC (HL)
    PUSH HL
    JP $0410
    ASSERT $ == $114F
