; At native movement speed the pair dispatcher is unreachable.
; Spend its space on the last six multiply bits and two common
; shot presets. The remaining presets keep the general samplers.
    ASSERT $ == $3CA9
SHOT_PRODUCT_TAIL:
    INCLUDE "../encounter/product-bits.asm"
    POP DE
    RET

    ASSERT $ == SHOT_AIM
    IF TUNE_SPLIT_AIM
    ; IX is the firing actor. Only state 1 follows the shared entry route.
    ; Read its current state even while independent ships are also firing.
    LD C,A
    LD A,(IX+10)
    DEC A
    LD HL,TUNE_SPREAD_COEF
    JR NZ,SHOT_AIM_SELECTED
    LD L,LOW TUNE_FORMATION_COEF
SHOT_AIM_SELECTED:
    LD A,(HL)
    OR A
    LD A,C
    RET Z
    JP TUNE_AIM
    ELSE
    LD C,A
    LD A,(TUNE_SPREAD_COEF)
    INC A
    LD A,C
    JP NZ,TUNE_AIM
    PUSH BC
    ; At 200%, floor(cone * 255 / 256) = max(cone-1,0).
    LD A,B
    SUB 1
    ADC A,0
    LD H,A
    JP TUNE_AIM_RANGE
    ENDIF

    ASSERT $ == SHOT_SPEED
    LD A,E
    AND A
    JP NZ,TUNE_SHOT_SPEED
    ; Only FE00 has a zero low byte. Coefficients are bounded at
    ; 128, so doubling carries only for the 150% preset.
    LD A,(TUNE_SPEED_COEF)
    LD C,A
    ADD A,A
    JR C,SHOT_SAMPLE
    CP $80
    JP NZ,TUNE_SHOT_SPEED
SHOT_SAMPLE:
    LD A,R
    ADD A,A
    OR 1
    XOR B
    BIT 7,C
    JR NZ,SHOT_STORE ; 150% uses the entire byte unchanged.
    ; At 125% the interval has 129 values. For any byte x,
    ; floor(129*x/256) = floor((x + bit7(x))/2).
    ; Keep the ninth bit through RRA so 255 maps to 128.
    LD C,A
    RLCA
    LD A,C
    ADC A,0
    RRA
SHOT_STORE:
    NEG
    LD (IX+8),A
    SBC A,A
    ADD A,D
    LD (IX+7),A
    RET

    ASSERT $ == $3D02
; D = 2*cone+1. For widths below 128 the circular distance to
; the base target must be <= cone + floor(cone*spread/256), which
; is at most 2*cone. A wider distance cannot yield a shot. Skip
; only those misses and retain the exact randomized test at 2BF5.
SHOT_CHECK_REACH:
    LD C,A
    BIT 7,B
    JR NZ,SHOT_POSSIBLE ; Avoid using D if twice the width wrapped.
    SUB (IY+3)
    JP P,SHOT_DISTANCE
    NEG ; abs(-128) = 128 as an unsigned byte.
SHOT_DISTANCE:
    CP D
    RET NC
SHOT_POSSIBLE:
    EXX
    LD HL,$9E44 ; Base for converting the selected slot to a view.
    EXX
    JP $2BEF ; Restore the selected target from C before sampling.
