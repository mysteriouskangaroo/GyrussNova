; 4F16 returns the unscaled vector in DE and BC. A regular pair needs
; two more increments. Chance needs one or two more, based on carry.
    SBC A,A
    LD HL,$91AE
    AND (HL)
    CALL Z,$4EF6
    JP $3166
