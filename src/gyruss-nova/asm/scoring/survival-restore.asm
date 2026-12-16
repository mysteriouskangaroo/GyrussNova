; Retired secondary alias row12 and unused primary row13. Secondary36C9
; now uses identical51AA data while retaining native vector selector12.
    ASSERT $ == $51B2
SURV_RESTORE_LOOP:
    PUSH BC
    LD A,C
    CALL $50F0 ; Native center-position body, with the record index supplied explicitly.
    LD DE,16
    ADD IX,DE
    POP BC
    INC C
    DJNZ SURV_RESTORE_LOOP
    RET
    DEFS $51C2-$,0
    ASSERT $ == $51C2
