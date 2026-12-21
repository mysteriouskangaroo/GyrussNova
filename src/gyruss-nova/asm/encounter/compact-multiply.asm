; The scaled build reserves 3CA9 for two-tick movement.
    PUSH BC
    PUSH DE
    LD H,A
    LD L,0
    LD D,L ; L=0; one byte keeps the launch wrapper in the old sampler span.
    LD B,8
NOVA_TUNING_MULTIPLY_BIT:
    ADD HL,HL
    JR NC,NOVA_TUNING_MULTIPLY_NEXT
    ADD HL,DE
NOVA_TUNING_MULTIPLY_NEXT:
    DJNZ NOVA_TUNING_MULTIPLY_BIT
    POP DE
    POP BC
    RET
