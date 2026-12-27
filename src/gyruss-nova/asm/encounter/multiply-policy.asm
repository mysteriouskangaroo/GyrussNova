; Generated unsigned 8-bit product.
    ; Seed the high bit without a branch. Carry masks E into L.
    PUSH DE
    ADD A,A
    LD H,A
    SBC A,A
    AND E
    LD L,A
    LD D,0
    ADD HL,HL
    JR NC,$+3
    ADD HL,DE
    JP SHOT_PRODUCT_TAIL
    DEFS $2C93-$,0
