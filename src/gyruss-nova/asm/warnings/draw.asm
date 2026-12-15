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
NOVA_LOOP_ENEMY_VECTOR:
    LD A,($9B2D)
    RRCA
    RRCA
    JP $41D3
    ASSERT $ == $4ADA
