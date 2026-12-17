; Retired secondary alias row12 and unused primary row13. Secondary36C9
; now uses identical51AA data while retaining native vector selector12.
    ASSERT $ == $51B2
SURV_RESTORE_LOOP:
    ; Same72 ordered writes as36 calls50F0; no per-pair lookup/stack overhead.
    ; Caller5052 reloads A; BC/DE/HL/IX are dead at its parameter-refresh sites.
    LDI
    LDI
    LD A,E
    ADD A,14
    LD E,A
    JR NC,SURV_RESTORE_NO_CARRY
    INC D
SURV_RESTORE_NO_CARRY:
    DJNZ SURV_RESTORE_LOOP
    RET
    DEFS $51C2-$,0
    ASSERT $ == $51C2
