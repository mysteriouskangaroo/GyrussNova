; Retired pointer rows20/21. Both primary consumers fold onto first waves;
; the secondary selector uses rows1/3/7/12/15 and never these bytes.
    ASSERT $ == $51F2
VECTOR_ADVANCE_OUTER:
    LD DE,16
    ADD IX,DE
    POP BC
    DEC B
    JP NZ,VECTOR_OUTER
    JP $05D7
    DEFS $5202-$,0
    ASSERT $ == $5202
