; Owned4ABB..4AD9. All originals were captured before this pass.
ENTRY_DRAW_ALL:
    LD HL,$9B03
    LD B,(HL)
    LD L,$10
ENTRY_DRAW_CELL:
    LD E,(HL)
    INC HL
    LD D,(HL)
    INC HL
    INC HL
    INC HL
    LD A,(HL)
    INC HL
    LD (DE),A
    RES 2,D
    LD A,$21
    LD (DE),A
    DJNZ ENTRY_DRAW_CELL
    RET
    ASSERT $ == $4AD2
; The old autonomous-vector trampoline has no remaining references:4ECB now
; selects its vector directly. Reuse these owned bytes for the life reset.
SPINNER_RESET_LIFE:
    LD ($930E),A ; A=0 from0910; preserve the native power-up clear and flags.
    LD ($900F),A
    RET
    DEFS $4ADA-$,$00
    ASSERT $ == $4ADA
