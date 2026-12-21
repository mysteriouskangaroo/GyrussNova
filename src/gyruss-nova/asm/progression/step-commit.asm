; B ticks and A final virtual phase. PAIR_ENTRY has already proved
; this straight run has no intermediate turn, transition or paint.
    LD ($9400),A
    LD A,($91AE)
    AND A
    JP NZ,$4998
    JP $4905
