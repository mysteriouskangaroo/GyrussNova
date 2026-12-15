; Retire duplicate pointer rows16/17. Regular phases share exactly the same
; first-wave row; chance and secondary pointers remain native.
; Only B (batch) survives into pointer selection; C is dead there and is
; overwritten by the per-actor transform. All pointers/formation data survive.
    ASSERT $ == $51D2
NOVA_FORMATION_POINTER_ROW:
    LD A,($960B)
    LD C,A
    AND 3
    CP 3
    LD A,C
    JR Z,NOVA_FORMATION_POINTER_NATIVE
    AND $FC
NOVA_FORMATION_POINTER_NATIVE:
    JP $4F42 ; Native SUB1 / wrap23 tail; regular rows23/3/7/11/15/19.
    ASSERT $ == $51E2
