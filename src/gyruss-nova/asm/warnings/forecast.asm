; Owned $52E6-$5328; source-defined warning implementation.
ENTRY_FORECAST:
    ; Preserve the previous stream's full bearing before reusing the
    ; scratch view. A single stream reads only $9B0B, never $9B09.
    LD A,($9B0B)
    PUSH AF
    LD IX,$9B24
    LD IY,$9B08
    LD (IY+7),64 ; Bound the private prediction, never the live route.
    CALL TUNE_ACTOR_VECTOR
    LD (IY+3),A
    LD (IY+0),$FF
    INC HL
    CALL $0474
    LD (IX+5),A
    LD (IX+10),1 ; Native route-state tag; selected catalog is safely in9B2F.
    LD HL,0
    LD ($9B26),HL ; Zero virtual fractions. Live actors keep theirs.
    LD ($9B2A),HL ; Reset the private timer and route state.
    POP AF
    JP ENTRY_FORECAST_PHASE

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
