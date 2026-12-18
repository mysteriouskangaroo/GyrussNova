; Owned $52EB-$5328; source-defined warning implementation.
ENTRY_FORECAST:
    LD IX,$9B24
    XOR A
    LD (IX+2),A
    LD (IX+3),A
    LD (IX+6),A
    LD (IX+7),A
    ; Virtual zero fractions only. Bins are proved against every actual retained
    ; fractional start and both chance clock phases; live actor state is untouched.
    LD IY,$9B08
    CALL TUNE_ACTOR_VECTOR
    LD (IY+3),A
    LD (IY+0),$FF
    INC HL
    CALL $0474
    LD (IX+5),A
    LD (IX+10),1 ; Native route-state tag; selected catalog is safely in9B2F.
    JP $549E

    ASSERT $ <= $5318
    DEFS $5318-$,$00
; A is the sampled selector: sixteen rotations at exactly16/256 turns.
; Bit0 remains independent for direction. No reroll or live-state change.
ENTRY_SELECT_BIN:
    AND $F0
    JP $027B
    ASSERT $ == $531D
ENTRY_FAST_CHANCE_PROFILE:
LIFE_VISIBLE_DIGIT:
    CALL $07BD
    RET Z ; Numeric lookup3362+0..9 is NZ; suppressed leading blank is Z.
    RST $20
    RET
    ASSERT $ == $5323
BONUS_STAR_FRAME:
    LD B,36
    XOR A
    JP $566B
    ASSERT $ <= $5329
    DEFS $5329-$,$00
