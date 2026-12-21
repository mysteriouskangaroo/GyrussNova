; Generated unsigned 8-bit product.
    PUSH DE
    LD H,A
    LD L,0
    LD D,L
    ADD HL,HL
    JR NC,$+3
    ADD HL,DE
    ADD HL,HL
    JR NC,$+3
    ADD HL,DE
    JP SHOT_PRODUCT_TAIL
    DEFS $2C93-$,0
