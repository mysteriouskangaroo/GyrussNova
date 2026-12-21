; Konami Gyruss (1983): physical gyrussk.2, maincpu $2000-$3FFF.
; Partial instruction reconstruction with reviewed labels; unknown storage remains DB.
; Source-built analysis only. See GAME_RULE_TRACES.md and tools/analysis-labels.tsv.
    INCLUDE "../capacity/addresses.asm"
    INCLUDE "../encounter/addresses.asm"
    ORG $2000
    DB $C6,$94,$32,$2C,$94,$C3,$0B,$08 ; $2000

; 930E selects paired shots. Two angles player-3/player+3, two display records per logical slot, stateFE.
ALLOCATE_PAIRED_PLAYER_SHOT:
    LD A,(0x3504) ; $2008 | 3A0435
    LD B,A ; $200B | 47
    LD A,(IX+0x0) ; $200C | DD7E00
    AND A ; $200F | A7
    JR NZ,0x2042 ; $2010 | 2030
    LD (IY+0x0),0x28 ; $2012 | FD360028
    LD (IY+0x4),0x28 ; $2016 | FD360428
    LD A,(0x9001) ; $201A | 3A0190
    SUB 0x3 ; $201D | D603
    LD (IY+0x3),A ; $201F | FD7703
    ADD A,0x6 ; $2022 | C606
    LD (IY+0x7),A ; $2024 | FD7707
    ADD A,0x2 ; $2027 | C602
    LD (IY+0x2),0x8 ; $2029 | FD360208
    LD (IY+0x6),0x8 ; $202D | FD360608
    LD (IY+0x1),0x5b ; $2031 | FD36015B
    LD (IY+0x5),0x5b ; $2035 | FD36055B
    LD (IX+0x0),0xfe ; $2039 | DD3600FE
    CALL 0x5c94 ; $203D | CD945C
    JR 0x204a ; $2040 | 1808
    ADD IX,DE ; $2042 | DD19
    EXX ; $2044 | D9
    ADD IY,DE ; $2045 | FD19
    EXX ; $2047 | D9
    DJNZ 0x200c ; $2048 | 10C2

; Three logical shot slots; FF single and FE paired paths. Radius advances5 through21xx, collision2D1A, retire2170.
UPDATE_THREE_PLAYER_SHOTS:
    LD IX,0x9300 ; $204A | DD210093
    LD IY,0x9900 ; $204E | FD210099
    LD DE,0x8 ; $2052 | 110800
    EXX ; $2055 | D9
    LD B,0x3 ; $2056 | 0603
    LD DE,0x10 ; $2058 | 111000
    PUSH BC ; $205B | C5
    PUSH DE ; $205C | D5
    LD A,(IX+0x0) ; $205D | DD7E00
    AND A ; $2060 | A7
    JR Z,0x20c7 ; $2061 | 2864
    INC A ; $2063 | 3C
    JP Z,0x20f1 ; $2064 | CAF120
    INC A ; $2067 | 3C
    JP Z,0x2119 ; $2068 | CA1921
    LD A,0x1 ; $206B | 3E01
    LD (0x936e),A ; $206D | 326E93
    JP 0x2170 ; $2070 | C37021
    DB $08,$B4,$14,$26,$5A,$38,$08,$46,$03,$05,$39,$01,$41,$01,$96,$08 ; $2073
    DB $B4,$14,$26,$59,$38,$08,$3C,$03,$05,$38,$01,$41,$01,$96,$08,$B4 ; $2083
    DB $14,$27,$58,$38,$08,$3C,$03,$05,$37,$01,$40,$01,$96,$08,$B4,$14 ; $2093
    DB $27,$57,$38,$08,$3C,$03,$05,$36,$01,$40,$01,$96,$08,$F0,$0A,$28 ; $20A3
    DB $46,$38,$08,$3C,$03,$05,$35,$01,$40,$01,$96,$3A,$17,$01,$32,$0D ; $20B3
    DB $94,$C3,$45,$4E ; $20C3
    POP DE ; $20C7 | D1
    ADD IX,DE ; $20C8 | DD19
    EXX ; $20CA | D9
    ADD IY,DE ; $20CB | FD19
    EXX ; $20CD | D9
    POP BC ; $20CE | C1
    DJNZ 0x205b ; $20CF | 108A
    RET ; $20D1 | C9
    DB $0A,$60,$12,$01,$60,$12,$0C,$60,$12,$17,$60,$12,$22,$60,$12,$2D ; $20D2
    DB $E0,$92,$01,$E0,$92,$0C,$E0,$92,$17,$E0,$92,$22,$E0,$92,$2D ; $20E2
    LD A,(IY+0x3) ; $20F1 | FD7E03
    ADD A,0x80 ; $20F4 | C680
    LD (IY+0x3),A ; $20F6 | FD7703
    CALL 0x2d1a ; $20F9 | CD1A2D
    JR Z,0x2106 ; $20FC | 2808
    LD A,(IY+0x2) ; $20FE | FD7E02
    ADD A,0x0 ; $2101 | C600
    LD (IY+0x2),A ; $2103 | FD7702
    LD A,(IY+0x3) ; $2106 | FD7E03
    ADD A,0x80 ; $2109 | C680
    LD (IY+0x3),A ; $210B | FD7703
    LD A,(IY+0x0) ; $210E | FD7E00
    ADD A,0x5 ; $2111 | C605
    LD (IY+0x0),A ; $2113 | FD7700
    JP 0x214d ; $2116 | C34D21
    LD A,(IY+0x3) ; $2119 | FD7E03
    ADD A,0x80 ; $211C | C680
    LD (IY+0x3),A ; $211E | FD7703
    CALL 0x2d1a ; $2121 | CD1A2D
    JR Z,0x212e ; $2124 | 2808
    LD A,(IY+0x2) ; $2126 | FD7E02
    ADD A,0x0 ; $2129 | C600
    LD (IY+0x2),A ; $212B | FD7702
    LD A,(IY+0x3) ; $212E | FD7E03
    ADD A,0x80 ; $2131 | C680
    LD (IY+0x3),A ; $2133 | FD7703
    LD A,(IY+0x2) ; $2136 | FD7E02
    LD (IY+0x6),A ; $2139 | FD7706
    LD A,(IY+0x1) ; $213C | FD7E01
    LD (IY+0x5),A ; $213F | FD7705
    LD A,(IY+0x0) ; $2142 | FD7E00
    ADD A,0x5 ; $2145 | C605
    LD (IY+0x0),A ; $2147 | FD7700
    LD (IY+0x4),A ; $214A | FD7704
    CP 0xf4 ; $214D | FEF4
    JR NC,0x2170 ; $214F | 301F
    DB $C3,$C7,$20,$09,$10,$06,$01,$10,$06,$09,$10,$06,$11,$10,$06,$19 ; $2151
    DB $10,$07,$21,$10,$06,$29,$10,$07,$31,$10,$07,$39,$10,$07,$41 ; $2161

; Clear logical state and output radius, plus second output record when paired-shot mode owns it.
RETIRE_PLAYER_SHOT:
    LD A,(0x930e) ; $2170 | 3A0E93
    AND A ; $2173 | A7
    JR NZ,0x2181 ; $2174 | 200B
    LD (IX+0x0),0x0 ; $2176 | DD360000
    LD (IY+0x0),0x0 ; $217A | FD360000
    JP 0x20c7 ; $217E | C3C720
    LD (IX+0x0),0x0 ; $2181 | DD360000
    LD (IY+0x0),0x0 ; $2185 | FD360000
    LD (IY+0x4),0x0 ; $2189 | FD360400
    DB $C3,$C7,$20 ; $218D

; The shot updater owns B throughout. Neither the steering arithmetic
; nor the art writer modifies BC. The alternate bank holds both strides.
    ASSERT $ == $2190
UPDATE_ENEMY_SHOTS:
    LD A,($A7FD)
    AND A
    RET NZ
    LD IX,$9330
    LD IY,$9E50
    LD DE,4
    LD BC,16
    EXX
    ASSERT $ == $21A4
    LD B,CAP_BULLET_COUNT
    CALL $1F10 ; C = 3E + bit 3 of the frame, common to every shot.
SHOT_NEXT:
    LD A,(IX+0)
    AND A
    JR Z,SHOT_ADVANCE
    INC A
    JR NZ,SHOT_RETIRE
    LD D,(IY+0)
    LD A,D
    CP $20
    JP C,SHOT_RETIRE
    LD L,(IX+8)
    LD H,(IX+7)
    LD E,(IX+3)
    ADD HL,DE
    ASSERT $ == $21C5
    LD (IY+0),H
    LD (IX+3),L
    DEC (IX+5)
    JR NZ,SHOT_PAINT
    LD A,(IY+3)
    ADD A,(IX+4)
    LD (IY+3),A
    LD D,(IX+9)
    LD E,(IX+10)
    LD H,0
    LD L,(IX+6)
    ADD HL,DE
    LD (IX+5),H
    LD (IX+6),L
SHOT_PAINT:
    CALL $3155
SHOT_ADVANCE:
    EXX
    ADD IY,DE
    ADD IX,BC
    EXX
    DJNZ SHOT_NEXT
    RET
SHOT_RETIRE:
    LD (IX+0),0
    LD (IY+0),0
    JR SHOT_ADVANCE
    DEFS $2203-$,0
    ASSERT $ == $2203
    DB $FD,$21,$04,$99,$3A,$00,$90,$3C,$C2,$C9,$22,$3A,$F0 ; $2200
    DB $92,$3C,$C0,$3A,$F1,$92,$A7,$CA,$A9,$22,$2A,$F2,$92,$5D,$54,$CB ; $2210
    DB $3A,$CB,$1B,$CB,$3A,$CB,$1B,$CB,$3A,$CB,$1B,$CB,$3A,$CB,$1B,$AF ; $2220
    DB $ED,$52,$22,$F2,$92,$7C,$C6,$23,$67,$FD,$7E,$00,$B7,$28,$03,$FD ; $2230
    DB $74,$00,$FD,$7E,$08,$B7,$28,$03,$FD,$74,$08,$FD,$B6,$00,$28,$79 ; $2240
    DB $FD,$7E,$00,$B7,$28,$25,$2A,$F4,$92,$11,$60,$03,$19,$22,$F4,$92 ; $2250
    DB $FD,$74,$03,$FD,$7E,$00,$FE,$2D,$30,$11,$3A,$01,$90,$94,$C6,$04 ; $2260
    DB $FE,$09,$30,$07,$FD,$36,$00,$00,$CD,$68,$5D,$FD,$7E,$08,$B7,$28 ; $2270
    DB $51,$2A,$F6,$92,$11,$A0,$FC,$19,$22,$F6,$92,$FD,$74,$0B,$FD,$7E ; $2280
    DB $08,$FE,$2D,$30,$3D,$3A,$01,$90,$94,$C6,$04,$FE,$09,$30,$33,$FD ; $2290
    DB $36,$08,$00,$CD,$68,$5D,$C3,$D2,$22,$21,$F1,$92,$36,$01,$2C,$36 ; $22A0
    DB $00,$2C,$FD,$7E,$00,$D6,$23,$77,$2C,$36,$00,$2C,$FD,$7E,$03,$77 ; $22B0
    DB $2C,$36,$00,$2C,$FD,$7E,$0B,$77,$C9,$AF,$32,$F0,$92,$3C,$32,$0E ; $22C0
    DB $93,$C9,$3A,$00,$94,$0F,$E6,$03,$21,$EF,$22,$CF,$FD,$21,$0C,$99 ; $22D0
    DB $FD,$77,$01,$FD,$77,$F9,$FD,$36,$02,$0D,$FD,$36,$FA,$0D,$C9,$64 ; $22E0
    DB $65,$66,$00 ; $22F0

; 2339 updates9010..90A0;23B0 additional group. Counts feed attack release324B; no global enemy capacity inferred yet.
UPDATE_ENEMY_OBJECT_GROUPS:
    DB $CD,$39,$23,$3A,$2E,$92,$32,$3E,$91,$CD,$B0,$23,$3A,$2E,$92,$32 ; $22F3
    DB $05,$96 ; $2303

; Require orbs on regular waves until this player dies on that stage.
; 961D bit7 persists through per-life setup and native two-player saves;
; next regular0E11 clears it. Native formation suppression value4 is not death.
; HL is scratch in22F3's existing object-update contract.9601/960E share H=96.
NOVA_REQUEST_REQUIRED_ORBS:
    LD HL,$9601
    LD A,($91AE)
    OR (HL)
    LD L,$0E
    OR (HL)
    RET NZ
    LD A,($961D)
    RLCA
    RET C ; Death marker: no replacement group on this stage.
    LD A,($9605)
    CP $12
    RET NC
    LD A,1
    LD ($924E),A
    RET
    ASSERT $ == $2321
NOVA_UNFINISHED_WAVE_OBJECTS:
    LD HL,$9605
    LD A,($924E)
    OR (HL) ; Pending group blocks completion until real actors are allocated.
    RET
    DEFS $232A-$,$00
    ASSERT $ == $232A

    DB $0F,$64,$01,$14,$74,$38,$04,$64,$02 ; $232A
    DB $02,$00,$00,$48,$00,$00 ; $2333

    INCLUDE "../capacity/primary.asm"
    INCLUDE "../scoring/background-update.asm"
    DB $01,$01,$01,$00,$01 ; $241B
    DB $00,$FF,$00,$01,$01,$00,$FF,$FF,$00,$00,$01,$01,$01,$FF,$00,$01 ; $2420
    DB $00,$FF,$00,$01,$01,$00,$FF,$FF,$FF,$00,$01,$FF,$FF,$FF,$FF,$00 ; $2430
    DB $FF,$FF,$FF,$00,$FF,$FF,$FF,$00,$FF,$FF,$00,$01,$01,$01,$01,$00 ; $2440
    DB $01,$01,$01,$00,$01,$01,$01,$00,$01,$01,$00,$32,$87,$01,$17,$6E ; $2450
    DB $6E,$83,$1C,$9E,$21,$11,$24,$E5,$DD,$7E,$00,$FE,$F0,$CA,$9B,$24 ; $2460
    DB $FE,$01,$CA,$8E,$24,$DD,$35,$00,$C3,$1B,$31,$21,$A6,$40,$D7,$EB ; $2470
    DB $5E,$23,$56,$23,$23,$3A,$61,$96,$E6,$0F,$4F,$C3,$EF,$07,$DD,$36 ; $2480
    DB $00,$00,$FD,$36,$00,$00,$21,$05,$96,$35,$C9,$CD,$BD,$5C,$DD,$36 ; $2490
    DB $00,$1F,$3A,$10,$96,$FE,$03,$D0,$DD,$E5,$C1,$FD,$E5,$D1,$21,$10 ; $24A0
    DB $96,$7E,$34,$87,$87,$21,$11,$96,$85,$6F,$71,$2C,$70,$2C,$73,$2C ; $24B0
    DB $72,$C9,$3A,$00,$94,$E6,$01,$C0,$21,$65,$94,$35,$C0,$01,$02,$00 ; $24C0
    DB $21,$00,$05,$97,$AE,$23,$10,$FC,$0D,$20,$F9,$C6,$D3,$C2,$FF,$07 ; $24D0
; 24E0 reads zero at0FFE instead of0808;24E8 now expects W=B4 at867B.
; Pointer-byte delta-03 cancels CP delta+03, preserving sum24C1..25C0 for1581.
    DB $3A,$FE,$0F,$47,$3A,$7B,$86,$FE,$B4,$20,$01,$04,$78,$32,$FF,$A7 ; $24E0
    DB $CD,$92,$4E,$11,$02,$03,$FF,$1C,$FF,$C3,$0B,$08,$26,$00,$DD,$7E ; $24F0
    DB $09,$6F,$11,$B0,$90,$29,$29,$29,$29,$19,$44,$4D,$6F,$26,$00,$11 ; $2500
    DB $60,$98,$29,$29,$19,$EB,$18,$96 ; $2510

; Record+00 is activity/state. FF uses13-word behavior dispatch2541 by+0A; FE transitions differ. Not a species table yet.
DISPATCH_ENEMY_OBJECT_STATE:
    LD A,(IX+0x0) ; $2518 | DD7E00
    AND A ; $251B | A7
    RET Z ; $251C | C8
    LD HL,0x922e ; $251D | 212E92
    INC (HL) ; $2520 | 34
    INC A ; $2521 | 3C
    JR Z,0x253d ; $2522 | 2819
    INC A ; $2524 | 3C
    JR Z,0x253d ; $2525 | 2803
    JP NZ,0x2a2b ; $2527 | C22B2A
    LD A,(IX+0xa) ; $252A | DD7E0A
    CP 0x7 ; $252D | FE07
    JP Z,0x463a ; $252F | CA3A46
    CP 0x8 ; $2532 | FE08
    JP Z,0x4713 ; $2534 | CA1347
    CP 0x0 ; $2537 | FE00
    JP Z,0x26be ; $2539 | CABE26
    RET ; $253C | C9
    JP SPEED_ACTOR ; FF and FE share a complete, native-size actor clock.
    RST 0x0030 ; $2540 | F7

; 13 little-endian targets selected by record+0A at253D/2540. Map each behavior against live waves before changing.
ENEMY_BEHAVIOR_POINTERS:
    DB $BE,$26,$CF,$26,$35,$27,$0A,$28,$78,$29,$AB,$29,$5B,$27,$3A,$46 ; $2541
    DB $13,$47,$7E,$47,$61,$26,$F3,$25,$1F,$26,$CD,$0E,$59,$CD,$04,$38 ; $2551
    DB $CD,$2C,$12,$A7,$20,$06,$CD,$57,$18,$CD,$30,$1F,$CD,$F3,$22,$CD ; $2561
    DB $AC,$25,$3A,$00,$94,$E6,$03,$C8,$21,$65,$94,$35,$C0,$11,$09,$03 ; $2571
    DB $FF,$11,$2C,$03,$FF,$11,$26,$03,$FF,$11,$1C,$03,$FF,$06,$00,$21 ; $2581
    DB $C0,$0B,$78,$86,$23,$10,$FC,$D6,$31,$C4,$00,$00,$AF,$32,$0C,$96 ; $2591
; Caption colors have only three4-byte rows at25CF. Raw9609&3 already
; gives regular phases0/1/2; the old ADD A,1 reached unrelated text at25DB.
; LD B,C1 leaves A unchanged with the same7T and byte sum as ADD A,1.
; B is dead: RST18/RST08 do not read it, and25C8 overwrites it with22.
;25B0 is a generated compensation byte preserving sum24C1..25C0=E6 for1581.
; The native subtraction/XOR/dispatch remain unchanged.
    DB $3E,$2A,$32,$65,$94,$CD,$82,$5C,$C3,$0B,$08,$3A,$09,$96,$06,$EF ; $25A1
    DB $E6,$03,$87,$87,$21,$CF,$25,$DF,$3A,$00,$94,$0F,$0F,$0F,$E6,$03 ; $25B1
    DB $CF,$21,$34,$83,$11,$E0,$FF,$06,$16,$77,$19,$10,$FC,$C9,$0F,$0F ; $25C1
    DB $0D,$0E,$00,$00,$0F,$0D,$01,$01,$00,$0F,$18,$87,$05,$EE,$47,$01 ; $25D1
    DB $83,$0F,$AE,$0F,$6D,$A7,$83,$92,$6E,$6E,$6E,$6E,$83,$FA,$39,$37 ; $25E1
    DB $D3,$9E,$CD,$CB,$4E,$CD,$81,$2D,$FD,$7E,$00,$FE,$34,$38,$03,$C3 ; $25F1
    DB $42,$27,$DD,$36,$05,$10,$DD,$36,$0A,$0C,$3A,$00,$90,$FD,$96,$03 ; $2601
    DB $FE,$80,$28,$05,$DD,$36,$07,$00,$C9,$DD,$36,$07,$01,$C9,$CD,$CB ; $2611
    DB $4E,$CD,$B3,$2B,$CD,$81,$2D,$DD,$7E,$05,$A7,$CA,$44,$26,$DD,$35 ; $2621
    DB $05,$06,$08,$DD,$CB,$07,$46,$20,$02,$06,$F8,$DD,$7E,$01,$80,$DD ; $2631
    DB $77,$01,$C9,$FD,$7E,$00,$FE,$A0,$D8,$C3,$A5,$26,$DD,$36,$05,$80 ; $2641
    DB $DD,$7E,$01,$C6,$40,$07,$E6,$01,$DD,$77,$07,$DD,$36,$0A,$0A,$C9 ; $2651
    DB $DD,$35,$05,$CA,$83,$26,$DD,$CB,$07,$46,$3A,$20,$01,$47,$28,$02 ; $2661
    DB $06,$FE,$DD,$7E,$01,$80,$DD,$77,$01,$CD,$CB,$4E,$CD,$B3,$2B,$C3 ; $2671
    DB $81,$2D,$DD,$7E,$09,$0F,$0F,$E6,$0F,$F7,$A5,$26,$A5,$26,$A5,$26 ; $2681
    DB $A5,$26,$A5,$26,$A5,$26,$B9,$26,$A5,$26,$A5,$26,$60,$87,$1D,$17 ; $2691
    DB $45,$F5,$FA,$9E,$3A,$1E,$93,$FE,$02,$D2,$6F,$29,$3A,$EE,$91,$A7 ; $26A1
    DB $C2,$6F,$29,$DD,$36,$0A,$02,$C9,$DD,$36,$0A,$03,$C9 ; $26B1
    LD A,($9000) ; Native entry clocks run independently of warning preparation.
    DB $3C,$20,$04,$DD,$35,$08,$C0,$DD,$36,$0A,$01,$C3,$61,$04,$3A,$00 ; $26C1
    DB $90,$3C,$20,$47,$DD,$7E,$07,$A7,$CC,$EF,$26,$DD,$35,$07,$CD,$16 ; $26D1
; Chance entry actors cannot fire. Skip the entire attempt before rendering,
; rather than spending its eligibility/window work before the existing veto.
; Both render entries reload A/flags/BC; regular entry retains one firing call.
    DB $4F,$3A,$AE,$91,$A7,$C2,$71,$31,$CD,$B3,$2B,$C3,$81,$2D ; $26E1

; +05&7F indexes pointer table577E;2*+06 reads angle/value pair. Selectorbit7 mirrors angle. FF/FE are state transitions.
READ_ENEMY_ROUTE_STEP:
    LD A,(IX+0x5) ; $26EF | DD7E05
    LD C,A ; $26F2 | 4F
    LD HL,0x577e ; $26F3 | 217E57
    AND 0x7f ; $26F6 | E67F
    RST 0x0010 ; $26F8 | D7
    EX DE,HL ; $26F9 | EB
    LD A,(IX+0x6) ; $26FA | DD7E06
    ADD A,A ; $26FD | 87
    RST 0x0008 ; $26FE | CF
    CP 0xff ; $26FF | FEFF
    JR Z,0x271c ; $2701 | 2819
    CP 0xfe ; $2703 | FEFE
    JR Z,0x272c ; $2705 | 2825
    BIT 0x7,C ; $2707 | CB79
    JR Z,0x2710 ; $2709 | 2805
    LD B,A ; $270B | 47
    LD A,(0x006d) ; $270C | 3A6D00
    SUB B ; $270F | 90
    LD (IX+0x1),A ; $2710 | DD7701
    INC HL ; $2713 | 23
    LD A,(HL) ; $2714 | 7E
    LD (IX+0x7),A ; $2715 | DD7707
    INC (IX+0x6) ; $2718 | DD3406
    RET ; $271B | C9
    LD A,(0x91ae) ; $271C | 3AAE91
    AND A ; $271F | A7
    JR NZ,0x2727 ; $2720 | 2005
    LD (IX+0xa),0x2 ; $2722 | DD360A02
    RET ; $2726 | C9
    LD (IX+0xa),0x4 ; $2727 | DD360A04
    RET ; $272B | C9
    LD (IX+0xa),0x5 ; $272C | DD360A05
    LD (IX+0xb),0xc0 ; $2730 | DD360BC0
    RET ; $2734 | C9
    DB $CD,$CB,$4E,$CD,$81,$2D,$FD,$7E,$00,$FE,$88,$30,$14,$DD,$7E,$01 ; $2735
    DB $D6,$BE,$FE,$02,$D8,$FE,$80,$30,$04,$DD,$35,$01,$C9,$DD,$34,$01 ; $2745
    DB $C9,$DD,$36,$0A,$06,$C9,$CD,$81,$2D,$CD,$B3,$2B,$CD,$16,$4F,$3A ; $2755
    DB $00,$94,$E6,$03,$47,$DD,$7E,$0F,$E6,$03,$B8,$C0,$DD,$7E,$0C,$47 ; $2765
    DB $3A,$75,$94,$80,$67,$DD,$7E,$0D,$47,$3A,$76,$94,$80,$6F,$CD,$01 ; $2775
    DB $40,$DD,$77,$01,$DD,$7E,$0D,$47,$3A,$76,$94,$80,$47,$FD,$7E,$00 ; $2785
    DB $90,$C6,$06,$FE,$0D,$D0,$DD,$7E,$0C,$47,$3A,$75,$94,$80,$47,$FD ; $2795
    DB $7E,$03,$90,$C6,$06,$FE,$0D,$D0,$3A,$76,$94,$DD,$86,$0D,$FD,$77 ; $27A5
    DB $00,$3A,$75,$94,$DD,$86,$0C,$FD,$77,$03,$DD,$36,$01,$40,$26,$00 ; $27B5
    DB $DD,$6E,$09,$11,$B0,$90,$29,$29,$29,$29,$19,$36,$FF,$23,$36,$40 ; $27C5
    DB $11,$08,$00,$19,$DD,$7E,$09,$77,$11,$03,$00,$19,$DD,$7E,$0C,$77 ; $27D5
    DB $2C,$DD,$7E,$0D,$77,$11,$60,$98,$DD,$6E,$09,$26,$00,$29,$29,$19 ; $27E5
    DB $EB,$FD,$E5,$E1,$ED,$A0,$ED,$A0,$ED,$A0,$ED,$A0,$DD,$36,$00,$00 ; $27F5
    DB $FD,$36,$00,$00,$C9,$3A,$00,$90,$3C,$C2,$5D,$29,$3A,$4E,$92,$A7 ; $2805
    DB $28,$0C,$DD,$7E,$0F,$FE,$07,$38,$05,$FE,$0A,$DA,$5D,$29,$21,$CB ; $2815
    DB $4E,$E5,$21,$B3,$2B,$E5,$DD,$7E,$09,$0F,$0F,$E6,$0F,$F7,$7C,$28 ; $2825
    DB $7C,$28,$7C,$28,$45,$28,$45,$28,$45,$28,$AE,$28,$E9,$28,$E9,$28 ; $2835
    DB $FD,$7E,$00,$FE,$38,$DA,$6C,$28,$DD,$CB,$06,$46,$CC,$58,$28,$CD ; $2845
    DB $81,$2D,$C9,$3A,$F3,$57,$DD,$CB,$0F,$46,$28,$03,$3A,$BD,$09,$DD ; $2855
    DB $77,$01,$DD,$CB,$06,$C6,$C9,$3A,$01,$90,$FD,$96,$03,$C6,$30,$FE ; $2865
    DB $61,$DA,$4D,$26,$C3,$A5,$26,$DD,$CB,$06,$46,$CC,$95,$28,$FD,$7E ; $2875
    DB $00,$FE,$40,$DA,$A5,$26,$DD,$BE,$07,$DC,$20,$29,$CD,$81,$2D,$C9 ; $2885
    DB $3A,$0A,$90,$67,$2E,$B0,$CD,$01,$40,$DD,$77,$01,$DD,$CB,$06,$C6 ; $2895
    DB $DD,$36,$07,$B0,$DD,$36,$0B,$00,$C9,$DD,$CB,$06,$46,$CC,$C6,$28 ; $28A5
    DB $FD,$7E,$00,$FE,$48,$DA,$A5,$26,$DD,$BE,$04,$38,$1C,$CD,$81,$2D ; $28B5
    DB $C9,$DD,$36,$04,$90,$DD,$CB,$06,$C6,$3A,$01,$90,$FD,$96,$03,$CB ; $28C5
    DB $2F,$CB,$2F,$C6,$C0,$DD,$77,$01,$C9,$DD,$7E,$04,$D6,$28,$DD,$77 ; $28D5
    DB $04,$C3,$4D,$26,$DD,$CB,$06,$46,$CC,$07,$29,$FD,$7E,$00,$FE,$4C ; $28E5
    DB $DA,$02,$29,$DD,$BE,$07,$DC,$20,$29,$CD,$81,$2D,$C9,$DD,$36,$0A ; $28F5
    DB $0B,$C9,$3A,$06,$90,$67,$2E,$98,$CD,$01,$40,$DD,$77,$01,$DD,$CB ; $2905
    DB $06,$C6,$DD,$36,$07,$98,$DD,$36,$0B,$00,$C9,$DD,$7E,$07,$D6,$14 ; $2915
    DB $DD,$77,$07,$6F,$DD,$34,$0B,$11,$06,$90,$DD,$CB,$0B,$46,$28,$01 ; $2925
    DB $1C,$1C,$DD,$CB,$0F,$46,$28,$01,$1C,$1A,$67,$CD,$01,$40,$47,$FD ; $2935
    DB $7E,$00,$FE,$50,$30,$0E,$D6,$A0,$FE,$40,$38,$08,$06,$E0,$FE,$70 ; $2945
    DB $38,$02,$06,$A0,$DD,$70,$01,$C9,$3A,$1E,$93,$FE,$02,$30,$0B,$3A ; $2955
    DB $EE,$91,$A7,$20,$05,$DD,$36,$0A,$02,$C9,$DD,$36,$01,$C0,$DD,$36 ; $2965
    DB $0A,$04,$C9,$CD,$16,$4F,$CD,$B3,$2B,$CD,$96,$29,$FD,$7E,$00,$C6 ; $2975
    DB $08,$FE,$10,$D0,$FD,$36,$00,$00,$DD,$36,$00,$00,$21,$05,$96,$35 ; $2985
    DB $C9,$DD,$7E,$09,$FE,$28,$CA,$C4,$30,$D2,$4B,$30,$3A,$AE,$91,$A7 ; $2995
    DB $CA,$81,$2D,$C3,$71,$31,$3A,$4E,$92,$A7,$28,$0C,$DD,$7E,$0F,$FE ; $29A5
    DB $07,$38,$05,$FE,$0A,$DA,$5D,$29,$CD,$CB,$4E,$CD,$5C,$2D,$CD,$B3 ; $29B5
    DB $2B,$3A,$0E,$92,$47,$FD,$7E,$00,$B8,$DA,$5D,$29,$FD,$7E,$00,$FE ; $29C5
    DB $90,$30,$2F,$CD,$0E,$2A,$DD,$46,$0B,$DD,$7E,$01,$90,$C8,$C6,$02 ; $29D5
    DB $FE,$05,$DA,$00,$2A,$FE,$80,$30,$09,$DD,$7E,$01,$D6,$04,$DD,$77 ; $29E5
    DB $01,$C9,$DD,$7E,$01,$C6,$04,$DD,$77,$01,$C9,$DD,$7E,$0B,$DD,$77 ; $29F5
    DB $01,$C9,$DD,$36,$0B,$C0,$C3,$DB,$29,$3A,$00,$94,$E6,$07,$47,$DD ; $2A05
    DB $7E,$0F,$E6,$07,$B8,$C0,$3A,$01,$90,$67,$2E,$28,$CD,$01,$40,$DD ; $2A15
    DB $7E,$04,$DD,$77,$0B,$C9,$DD,$7E,$00,$FE,$F0,$CA,$4A,$2B,$FE,$01 ; $2A25
    DB $CA,$4B,$2A,$3D,$DD,$77,$00,$FD,$7E,$02,$FE,$48,$C8,$FE,$88,$C8 ; $2A35
    DB $CD,$1B,$31,$C3,$41,$2B ; $2A45
    INCLUDE "../scoring/expired-enemy.asm"
    DB $CD ; $2A84
    DB $FE,$55,$3A,$AE,$91,$A7,$20,$30 ; $2A85
    INCLUDE "../scoring/formation-bonus.asm"
    DB $14,$87,$01,$73,$83,$2A ; $2AAF
    DB $EE,$6D,$FA,$37,$83,$39,$B1,$9E ; $2AB5
    INCLUDE "../scoring/formation-queue.asm"
    DB $B4,$85,$01,$83,$37,$EE ; $2ADF
    DB $39,$F5,$6D,$47,$83,$9E ; $2AE5
    INCLUDE "../scoring/native-orb-awards.asm"
    DB $2B,$0A,$2C ; $2B22 | Unchanged native glyph/award table.
    DB $0B,$2B,$0A,$2C,$0B,$2D,$0D,$DD,$36,$00,$20,$FF,$3A,$07,$94,$A7 ; $2B25
    DB $20,$05,$FD,$36,$02,$48,$C9,$FD,$36,$02,$88,$C9,$3A,$00,$94,$E6 ; $2B35
    DB $01,$C8,$C3,$CB,$4E,$CD,$96,$2B,$DD,$36,$00,$1F,$3A,$10,$96,$FE ; $2B45
    DB $03,$DC,$A7,$9B,$3A,$AE,$91,$A7,$28,$0A,$21,$7E,$91,$3A,$96,$09 ; $2B55
    DB $86,$27,$77,$C9,$DD,$7E,$09,$FE,$28,$C0,$3A,$F0,$92,$A7,$C0,$FD ; $2B65
    DB $7E,$00,$32,$04,$99,$32,$0C,$99,$FD,$7E,$03,$C6,$03,$32,$07,$99 ; $2B75
    DB $D6,$06,$32,$0F,$99,$AF,$32,$F1,$92,$3D,$32,$F0,$92,$C3,$62,$5D ; $2B85
    DB $C9,$3A,$AE,$91,$A7,$C2,$A8,$2B,$DD,$7E,$09,$FE,$28,$DA,$B2,$5C ; $2B95
    DB $C3,$45,$5D,$3A,$0D,$96,$CB,$47,$C2,$45,$5D,$C3,$B2,$5C ; $2BA5
; Nova enemy fire v3. Same entry/end and embedded parameter records as original.
; 5 eligible phases per64 versus4:25% more opportunities, not guaranteed shots.
; Widen the existing cone by floor(width/4); keep native cooldown/window/pool caps.
; C caches the target until acceptance. AF-prime is scratch inside saved NMI state;
; no live AF-prime flow crosses callers into this routine (renderer4E77 owns its own).
; Bullet fields+01/+02 have no consumers in2190,39B1,5921/5B79; omit those dead writes.
; No ROM/RAM allocation. See docs/ENEMY_FIREPOWER.md for liveness and timing limits.
NOVA_TRY_ENEMY_SHOT:
    INCLUDE "../progression/fire-policy.asm"
    ; All four profiles accept low-nibble matches. Only a mismatch
    ; in bit 2 alone depends on the real frame's firing mask (0B vs 0F).
    LD B,A
    XOR (IX+15)
    AND $0F
    JR Z,NOVA_FIRE_ELIGIBLE
    CP 4
    RET NZ
    CALL $335A ; B still holds the real frame for the optional phase.
    RET NZ
    NOP
NOVA_FIRE_ELIGIBLE:
    ASSERT $ == $2BC6
    LD A,($939E)
    AND A
    RET Z
    LD A,($9000)
    INC A
    RET NZ
    LD A,($90BE)
    AND A
    RET NZ
    LD A,($92AE)
    LD B,A
    NOP
    NOP
    NOP
    NOP
    NOP ;100% uses the stock firing half-cone.
    ADD A,A
    INC A
    LD D,A
NOVA_TARGET_CURRENT:
    LD A,($943C)
    AND 15
    CP 15
    LD A,($900D)
    JR Z,NOVA_NATIVE_TARGET
    LD A,($9001)
NOVA_NATIVE_TARGET:
    CALL TUNE_AIM ;100% preserves native current/lead aiming; extras randomize.
    DEFS $2BF5-$,0
    LD C,A
NOVA_TARGET_READY:
    SUB (IY+3)
    ADD A,B
    CP D
    RET NC
    ; Restore the native challenge veto: no bonus-stage enemy projectiles.
    LD A,($91AE)
    AND A
    RET NZ
    LD A,($911E)
NOVA_FIRE_RADIUS_READY:
    LD B,A
    LD A,(IY+0)
    CP B
    RET C
    CALL CAP_BULLET_LIMIT ; Keep target C; scaled stage/population caps.
    AND A
    RET Z
    LD HL,$9330
    LD DE,$0010
    EXX
    LD HL,$9E50
    LD DE,$0004
    LD B,A
NOVA_SCAN_SLOT:
    EXX
    LD A,(HL)
    AND A
    JR Z,NOVA_INIT_SHOT
    ADD HL,DE
    EXX
    ADD HL,DE
    DJNZ NOVA_SCAN_SLOT
    RET
; Native1AEC reuses9300..93D0 as death particles, but its1B4D cleanup
; originally knew only9900..9937. Clear the relocated ten shot pictures too.
; Enter the existing cleanup AFTER its mover clear: the three added attackers
; must keep their identities/views until the native death barrier returns them.
    ASSERT $ == CAP_DEATH_SHOTS
    XOR A
    LD HL,$9E50
    LD DE,4
    LD B,10
    CALL CAP_SHOT_CLEAN_TAIL
    LD C,$38 ; B=0 from cleanup: replay displaced native BC0038 at1B70.
    RET
    ASSERT $ == $2C37
    DB $0E,$6E,$1E,$1A,$6A,$38,$06,$96,$03,$03,$00,$00,$46,$00,$00
    DB $0E,$6E,$1E,$1A,$6A,$38,$06,$96,$03,$03,$70,$01,$46,$00,$00
    ASSERT $ == $2C55
NOVA_INIT_SHOT:
; Only successful allocations use AF-prime. Player target is sampled once.
    LD A,C
    EX AF,AF'
    LD B,(IY+3)
    LD D,(IY+0)
    LD E,(IX+3)
    PUSH HL
    EX (SP),IX ; Same saved actor IX, with fewer stack transfers.
    EXX
    PUSH HL
    EX (SP),IY ; Same saved actor IY; stack restore order remains IY then IX.
    EXX
; Preserve native position/fraction and all consumed projectile fields.
    LD (IY+3),B
    LD (IY+0),D
    LD (IX+3),E
    LD A,($960A)
    ADD A,A
    LD HL,$4474
    RST $08
    LD E,A
    INC HL
    LD D,(HL)
    CALL TUNE_SHOT_SPEED
    JP $2C99
    ASSERT $ == $2C82
NOVA_TUNING_MULTIPLY:
    PUSH BC
    PUSH DE
    LD H,A
    LD L,0
    LD D,L ; L=0; one byte keeps the launch wrapper in the old sampler span.
    LD B,8
NOVA_TUNING_MULTIPLY_BIT:
    ADD HL,HL
    JR NC,NOVA_TUNING_MULTIPLY_NEXT
    ADD HL,DE
NOVA_TUNING_MULTIPLY_NEXT:
    DJNZ NOVA_TUNING_MULTIPLY_BIT
    POP DE
    POP BC
    RET
    ASSERT $ == $2C93
    CALL TUNE_AST_ROLL
    JP $5CFE
    ASSERT $ == $2C99
    LD A,(IY+0)
    LD H,$28
    SUB H
    LD H,A
    LD L,(IX+3)
    LD D,H
    LD E,L
    SRL D
    RR E
    SRL D
    RR E
    AND A
    SBC HL,DE
    LD D,B ; Original actor angle, retained since the position copy/speed sample.
    LD E,0
    NOP ; Keep the accepted-target observation point at2CB5.
    EX AF,AF'
NOVA_TARGET_FOR_TRAJECTORY:
    SUB D
    ADD A,3
    CP 7
    JR C,NOVA_STRAIGHT_SHOT
    SUB 3
    LD B,1
    JP P,NOVA_TURN_READY
    NEG
    LD B,$FF
NOVA_TURN_READY:
    LD (IX+4),B
    LD D,A
    ADD A,A
    ADD A,A
    ADD A,A
    LD E,A ; 8*angle, only consumed for D<32.
    LD B,0
    CALL NOVA_DIVIDE
    LD (IX+5),B
    LD (IX+9),B
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    ADD HL,HL
    LD B,0
    CALL NOVA_DIVIDE
    LD (IX+6),B
    LD (IX+10),B
    LD A,($9444)
    ADD A,A
    LD B,A
    LD A,($905E)
    ADD A,6
    SUB B
    LD ($90BE),A
NOVA_ACTIVATE_SHOT:
    LD (IX+0),$FF
    JR $2D01
    DEFS $2D01-$,0
    CALL $1F10 ; Same frame base when painting a newly allocated shot.
    CALL $3155
    POP IY
    POP IX
    LD A,(IY+0)
    CP $90
    JP C,$5CAC
    RET
NOVA_STRAIGHT_SHOT:
    LD (IX+5),0
    JR NOVA_ACTIVATE_SHOT
    ASSERT $ == $2D1A
    CALL NOVA_ART_PHASE
    RET NZ
    LD A,(IY+3)
    ADD A,8
    RLCA
    RLCA
    LD C,A
    AND 3
    LD HL,$321F
    RST $08
    LD (IY+2),A
    LD A,(IY+0)
    RLCA
    RLCA
    RLCA
    AND 7
    LD HL,$320D
    RST $10
    LD A,C
    RLCA
    RLCA
    AND 7
    EX DE,HL
    RST $08
    LD (IY+1),A
    RET
NOVA_ART_PHASE:
    LD A,($9400)
    XOR (IX+15)
    AND 7
    RET
    ASSERT $ == $2D4F
    DB $20,$28,$00,$11,$10,$16,$20,$15,$30,$0B,$40,$0B,$FF
    ASSERT $ == $2D5C
    CALL NOVA_ART_PHASE
    RET NZ
    LD A,(IX+1)
    CP $80
    JR C,NOVA_DEFAULT_ART
    LD A,(IY+0)
    RRCA
    RRCA
    RRCA
    RRCA
    AND 15
    LD HL,$31E1
    RST $10
    EX DE,HL
    JP NOVA_ORIENT
    ASSERT $ == $2D78
PARKED_STRIDES:
    EXX
    LD DE,16
    LD BC,4
    EXX
    RET
    ASSERT $ == $2D81
    LD A,($9400)
    XOR (IX+15)
    AND 7
    RET NZ
NOVA_DEFAULT_ART:
    LD A,(IY+0)
    RRCA
    RRCA
    RRCA
    RRCA
    AND 15
    LD HL,$3B51
    RST $10
    PUSH DE
    LD A,(IX+1)
    ADD A,8
    RRCA
    RRCA
    RRCA
    RRCA
    AND 14
    LD HL,$3B71
    RST $18
    LD E,(HL)
    INC HL
    LD D,(HL)
    POP HL
    ADD HL,DE
    JR NOVA_ORIENT
NOVA_DIVIDE_FINAL:
    SUB D
    INC B
    JR NC,NOVA_DIVIDE_FINAL
    LD H,A
    RET
    ASSERT $ == $2DB4
NOVA_ORIENT:
    LD A,(IY+3)
    ADD A,8
    LD C,A
    RLCA
    RLCA
    RLCA
    RLCA
    AND 7
    LD B,A
    ADD A,A
    ADD A,B
    RST $18
    BIT 7,C
    JR NZ,NOVA_MIRROR
    LD A,(HL)
    LD (IY+1),A
    INC HL
    LD A,(HL)
    LD (IY+5),A
    INC HL
    LD A,(HL)
    JR NOVA_COLOR
NOVA_MIRROR:
    LD A,(HL)
    LD (IY+5),A
    INC HL
    LD A,(HL)
    LD (IY+1),A
    INC HL
    LD A,(HL)
    XOR $C0
NOVA_COLOR:
    LD B,A
    LD A,(IX+9)
    RRCA
    RRCA
    AND $0F
    LD HL,$3201
    RST $18
    LD A,B
    ADD A,(HL)
    LD (IY+2),A
    LD (IY+6),A
    RET
; A small angular divisor formerly took up to 64 iterations per quotient.
; For D<32, subtract exact groups of eight, then keep the native failed
; subtraction and the low fraction in L. No large-divisor wraparound.
NOVA_DIVIDE:
    LD A,D
    CP 32
    LD A,H
    JR NC,NOVA_DIVIDE_FINAL
NOVA_DIVIDE_EIGHT:
    SUB E
    JR C,NOVA_DIVIDE_RESTORE
    LD C,A
    LD A,B
    ADD A,8
    LD B,A
    LD A,C
    JR NOVA_DIVIDE_EIGHT
NOVA_DIVIDE_RESTORE:
    ADD A,E
    JR NOVA_DIVIDE_FINAL
    ASSERT $ == $2E0B
    DB $5E ; Unreachable after JR. Preserve the 405C region XOR.
    ASSERT $ == $2E0C
    DB $CD,$D9,$2F,$C9,$CD,$0E,$59,$CD,$04 ; $2E0C
    DB $38,$CD,$57,$18,$CD,$30,$1F,$CD,$F3,$22,$21,$65,$94,$35,$C0,$21 ; $2E15
    DB $8E,$91,$36,$02,$CD,$5D,$2E,$21,$50,$15,$06,$00,$AF,$86,$23,$10 ; $2E25
    DB $FC,$D6,$95,$C2,$00,$00,$AF,$32,$AD,$93,$32,$4E,$92,$32,$BE,$92 ; $2E35
    DB $32,$1E,$93,$32,$5E,$93,$32,$EE,$91,$32,$5D,$93,$32,$0E,$96,$32 ; $2E45
    DB $3E,$90,$32,$78,$94,$C3,$0B,$08,$21,$0E,$90,$36,$00,$3A,$01,$96 ; $2E55
    DB $A7,$20,$01,$34,$C3,$71,$41,$0E,$00,$CD,$60,$30,$C9,$CD,$06,$2F ; $2E65
    DB $C9,$CD,$06,$2F,$FD,$34,$02,$FD,$34,$06,$C9,$0E,$00,$CD,$60,$30 ; $2E75
    DB $FD,$34,$02,$FD,$34,$06,$C9,$C3,$06,$2F,$CD,$07,$02,$C0,$CD,$82 ; $2E85
    DB $5C,$21,$00,$90,$11,$01,$90,$01,$AF,$03,$36,$00,$ED,$B0,$CD,$CB ; $2E95
    DB $0E,$21,$00,$96,$11,$01,$96,$01,$1F,$00,$36,$00,$ED,$B0,$AF,$32 ; $2EA5
    DB $00,$94,$32,$76,$94,$32,$75,$94,$32,$78,$94,$32,$3E,$92,$CD,$2E ; $2EB5
    DB $17,$3A,$D6,$09,$32,$00,$96,$32,$9E,$92,$3E,$24,$32,$01,$96,$32 ; $2EC5
    DB $05,$96,$21,$50,$94,$34,$7E,$E6,$01,$87,$87,$32,$0A,$96,$87,$32 ; $2ED5
    DB $09,$96,$32,$0B,$96,$AF,$32,$76,$94,$32,$FD,$A7,$3E,$03,$32,$44 ; $2EE5
    DB $94,$CD,$71,$41,$3A,$D7,$06,$32,$2C,$94,$3A,$21,$44,$32,$2B,$94 ; $2EF5
    DB $C9,$FD,$7E,$00,$D6,$04,$FE,$F8,$D2,$FF,$2F,$0F,$0F,$E6,$30,$47 ; $2F05
    DB $FD,$7E,$03,$C6,$08,$4F,$0F,$0F,$0F,$E6,$0E,$80,$21,$54,$2F,$CF ; $2F15
    DB $CB,$79,$20,$10,$FD,$77,$01,$3C,$FD,$77,$05,$23,$7E,$FD,$77,$02 ; $2F25
    DB $FD,$77,$06,$C9,$FD,$77,$05,$3C,$FD,$77,$01,$23,$7E,$EE,$C0,$FD ; $2F35
    DB $77,$02,$FD,$77,$06,$CB,$67,$C0,$FD,$7E,$05,$FD,$77,$01,$C9,$B2 ; $2F45
    DB $5E,$B0,$5E,$AE,$5E,$AC,$5E,$AA,$DE,$AC,$DE,$AE,$DE,$B0,$DE,$BC ; $2F55
    DB $5E,$BA,$5E,$B8,$5E,$B6,$5E,$B4,$DE,$B6,$DE,$B8,$DE,$BA,$DE,$C0 ; $2F65
    DB $4E,$BF,$4E,$BF,$4E,$BF,$4E,$BE,$CE,$BF,$CE,$BF,$CE,$BF,$CE,$EF ; $2F75
    DB $4E,$EE,$4E,$EE,$4E,$EE,$4E,$C1,$CE,$EE,$CE,$EE,$CE,$EE,$CE,$FD ; $2F85
    DB $7E,$00,$07,$07,$07,$E6,$07,$21,$B0,$2F,$D7,$FD,$7E,$03,$C6,$08 ; $2F95
    DB $4F,$0F,$0F,$0F,$E6,$0E,$EB,$CF,$C3,$25,$2F,$1B,$15,$1B,$15,$0B ; $2FA5
    DB $15,$FB,$14,$EB,$14,$DB,$14,$C0,$2F,$C0,$2F,$82,$69,$81,$69,$81 ; $2FB5
    DB $69,$81,$69,$80,$E9,$81,$E9,$81,$E9,$81,$E9,$4E,$86,$01,$B5,$B1 ; $2FC5
    DB $47,$F5,$37,$9E,$FD,$7E,$00,$C6,$04,$FE,$09,$DA,$FF,$2F,$3A,$00 ; $2FD5
    DB $94,$21,$16,$11,$CB,$4F,$28,$03,$21,$26,$11,$FD,$7E,$03,$C6,$08 ; $2FE5
    DB $4F,$0F,$0F,$0F,$E6,$0E,$CF,$C3,$25,$2F,$FD,$36,$01,$00,$FD,$36 ; $2FF5
    DB $05,$00,$FD,$36,$02,$00,$FD,$36,$06,$00,$C9,$21,$00,$98,$11,$01 ; $3005
    DB $98,$01,$FF,$07,$36,$00,$ED,$B0 ; $3015
    LD ($C000),A
    JP PROG_BOOT ; Prepare tuned vectors, then native shared-RAM initialization.
    DB $0A,$80 ; $3023
    DB $09,$01,$80,$09,$0B,$80,$09,$15,$80,$09,$1F,$80,$09,$29,$80,$09 ; $3025
    ; READY record3042: destination8657 (x88,y184), four tiles below stock.
    ; Shared40DE pointer feeds both07EF drawing and381C erasing; no timing change.
    DB $33,$80,$09,$3D,$80,$09,$47,$80,$09,$51,$80,$09,$5B,$57,$86,$01 ; $3035
    DB $6D,$0F,$EE,$01,$A7,$9E,$CD,$55,$30,$FD,$34,$02,$FD,$34,$06,$C9 ; $3045
    DB $3A,$00,$94,$0E,$00,$CB,$5F,$20,$02,$0E,$0A,$FD,$7E,$00,$C6,$04 ; $3055
    DB $FE,$09,$DA,$FF,$2F,$FD,$7E,$03,$C6,$08,$47,$0F,$0F,$0F,$E6,$0E ; $3065
    DB $21,$A1,$30,$CF,$CB,$78,$20,$11,$81,$FD,$77,$01,$3C,$FD,$77,$05 ; $3075
    DB $23,$7E,$FD,$77,$02,$FD,$77,$06,$C9,$81,$FD,$77,$05,$3C,$FD,$77 ; $3085
    DB $01,$23,$7E,$EE,$C0,$FD,$77,$02,$FD,$77,$06,$C9,$9E,$5E,$9C,$5E ; $3095
    DB $9A,$5E,$98,$5E,$96,$DE,$98,$DE,$9A,$DE,$9C,$DE,$11,$87,$0E,$B1 ; $30A5
    DB $47,$0F,$83,$FA,$8B,$EE,$A7,$0F,$6D,$83,$B1,$47,$8B,$A7,$9E,$3A ; $30B5
    DB $00,$94,$E6,$06,$C6,$78,$FD,$77,$01,$3C,$FD,$77,$05,$FD,$36,$02 ; $30C5
    DB $F8,$FD,$36,$06,$F8,$C9 ; $30D5
    INCLUDE "../scoring/parked-art.asm"
    DB $FD,$7E,$00,$21,$99,$31,$0F,$0F,$0F,$0F ; $311B
    DB $E6,$0F,$D7,$EB,$DD,$7E,$00,$0F,$0F,$0F,$E6,$06,$85,$6F,$30,$01 ; $3125
    DB $24,$7E,$FD,$77,$01,$47,$23,$7E,$E6,$F0,$4F,$FD,$7E,$02,$E6,$0F ; $3135
    DB $81,$4F,$FD,$71,$02,$CB,$61,$C8,$04,$FD,$70,$05,$FD,$71,$06,$C9 ; $3145
    ASSERT $ == $3155
    LD (IY+2),8
    LD A,(IY+0)
    RLCA
    RLCA
    RLCA
    AND 6 ; Twice the top two radius bits.
    ADD A,C
    LD (IY+1),A
    RET
    ASSERT $ == $3166
; Last increment, then the original chance veto, firing and art selection.
    CALL $4EF6
    CALL $26E2
    JP SPEED_RESTORE
    DEFS $3171-$,0
    ASSERT $ == $3171
    LD A,($960D)
    RRCA
    JP NC,$2D81 ; Preserve every native normal-art phase, including subticks.
    NOP ; Keep the six native stage pointers and dispatch at fixed addresses.
    JP SPEED_CHANCE_RENDER ; Defer superseded special-art paints only.
    DB $0F,$0F,$E6,$1F,$F7,$0C,$2E,$6C,$2E ; $317C
    DB $72,$2E,$76,$2E,$80,$2E,$8C,$2E,$B4,$85,$01,$83,$83,$83,$3A,$EE ; $3185
    DB $6D,$37,$83,$9E,$B9,$31,$B9,$31,$B9,$31,$B9,$31,$B9,$31,$C1,$31 ; $3195
    DB $C1,$31,$C9,$31,$C9,$31,$D1,$31,$D1,$31,$D9,$31,$D9,$31,$D9,$31 ; $31A5
    DB $D9,$31,$D9,$31,$60,$D8,$5E,$D8,$5C,$D8,$5E,$D8,$62,$D8,$60,$D8 ; $31B5
    DB $5E,$D8,$60,$D8,$64,$C8,$62,$D8,$60,$D8,$62,$D8,$66,$C8,$65,$C8 ; $31C5
    DB $65,$C8,$66,$C8,$67,$C8,$66,$C8,$67,$C8,$67,$C8,$91,$3D,$51,$3E ; $31D5
    DB $51,$3E,$51,$3E,$51,$3E,$11,$3F,$11,$3F,$D1,$3F,$D1,$3F,$11,$3C ; $31E5
    DB $D1,$3C,$D1,$3C,$91,$3D,$91,$3D,$91,$3D,$91,$3D,$00,$00,$00,$01 ; $31F5
    DB $01,$01,$02,$03,$03,$03,$00,$03,$23,$32,$23,$32,$2B,$32,$2B,$32 ; $3205
    DB $33,$32,$3B,$32,$3B,$32,$43,$32,$43,$32,$88,$08,$48,$C8,$34,$33 ; $3215
    DB $32,$31,$30,$31,$32,$33,$37,$36,$36,$36,$35,$36,$36,$36,$3A,$39 ; $3225
    DB $39,$39,$38,$39,$39,$39,$3D,$3C,$3C,$3C,$3B,$3C,$3C,$3C,$26,$26 ; $3235
    DB $26,$26,$26,$26,$26,$26 ; $3245

; Uses9605,924E,91DE/913E,timers921E/90FE/912E and group table336D, then transfers candidate to free active record.
RELEASE_FORMATION_ATTACK:
    DB $3A,$00,$90,$3C,$C0,$3A,$01,$96,$A7 ; $324B
    JP $5080 ; Survival controller covers both entry and settled combat phases.

; Service a requested orb group even when no ordinary enemy remains.
;3481 checks three slots, plus9060 for fourth-and-later groups. Its busy
; fallback3280 uses five ordinary slots while924E is set, freeing9060..9090.
    LD A,($924E)
    AND A
    JP NZ,$3481
    LD A,($9605)
    AND A
    RET Z
    ASSERT $ == $3263

    DB $3A,$DE,$91,$47,$3A,$3E,$91,$90 ; $3263
    DB $D0,$3A,$1E,$92,$A7,$20,$0E,$3A,$FE,$90,$A7,$C0,$3A,$2E,$91,$A7 ; $326B
    DB $C8,$32,$1E,$92,$C9,$21,$6E,$91,$7E,$34,$E6,$07,$87,$87,$21,$6D ; $327B
    DB $33,$DF,$5E,$23,$56,$D5,$23,$5E,$23,$56,$EB,$11,$10,$00,$D9,$E1 ; $328B
    DB $11,$04,$00,$06,$05,$D9,$7E,$3C,$CA,$AC,$32,$19,$D9,$19,$10,$F5 ; $329B
    DB $C9,$22,$6B,$94,$D9,$22,$6D,$94,$C3,$58,$9A,$11,$10,$00,$D9,$21 ; $32AB
    DB $10,$98,$11,$08,$00,$3A,$4E,$92,$A7,$20,$0C ; $32BB
    CALL $509F
    NOP
    NOP
    DB $30,$0A ; $32CB
    LD B,A
    NOP
    DB $C3,$D0,$9B,$06,$05,$C3,$D0,$9B,$2F,$C6,$25,$CB ; $32CF
    DB $3F,$C6,$03,$47,$C3,$D0,$9B,$D9,$7E,$A7,$CA,$EE,$32,$19,$D9,$19 ; $32DB
    DB $10,$F5,$C9,$E5,$FD,$E1,$DD,$2A,$6B,$94,$FD,$35,$00,$FD,$36,$01 ; $32EB
    DB $C0,$FD,$36,$06,$00,$FD,$36,$07,$00,$FD,$36,$0A,$03,$DD,$7E,$09 ; $32FB
    DB $FD,$77,$09,$DD,$7E,$0C,$FD,$77,$0C,$DD,$7E,$0D,$FD,$77,$0D,$DD ; $330B
    DB $36,$00,$00,$D9,$EB,$2A,$6D,$94,$7E,$12,$36,$00,$2C,$1C,$ED,$A0 ; $331B
    DB $ED,$A0,$ED,$A0,$3A,$05,$96,$FE,$03,$30,$04,$21,$1E,$93,$34,$21 ; $332B
    DB $1E,$92,$35,$C0,$3A,$7E,$90,$32,$FE,$90,$C9 ; $333B
    INCLUDE "../warnings/chance-step.asm"
    DB $6E,$17,$8F,$73,$C0,$76,$41,$92,$E0 ; $3362
    DB $1A,$83 ; $336B

; Eight4-byte group descriptors selected by916E&7. Candidate logical and output pointers move together; audit full ownership.
ATTACK_GROUP_POINTERS:
    DB $60,$98,$B0,$90,$74,$98,$00,$91,$84,$98,$40,$91,$94,$98,$80,$91 ; $336D
    DB $A4,$98,$C0,$91,$B4,$98,$00,$92,$C8,$98,$50,$92,$DC,$98,$A0,$92 ; $337D
    DB $50,$2D,$70,$16,$80,$14,$60,$05,$40,$11,$FF,$2F,$2F,$2F,$2F,$2F ; $338D
    DB $2F,$2F,$02,$03,$07,$08,$0A,$2F,$2F,$0B,$0F,$11,$12,$14,$2F,$2F ; $339D
    DB $15,$16,$17,$18,$14,$19,$2F,$1D,$20,$21,$24,$14,$25,$2F,$26,$28 ; $33AD
    DB $29,$2A,$2F,$25,$2F,$2B,$2C,$2D,$2E,$30,$25,$2F,$33,$35,$36,$37 ; $33BD
    DB $14,$25,$2F,$39,$3A,$3C,$3D,$14,$3E,$2F,$3F,$40,$41,$42,$44,$45 ; $33CD
    DB $46,$4C,$4D,$4D,$4D,$4E,$51,$52,$53,$54,$54,$57,$59,$5A,$5B,$5D ; $33DD
    DB $5E,$5E,$5F,$14,$60,$61,$62,$63,$63,$64,$65,$66,$67,$6B,$6C,$6E ; $33ED
    DB $6F,$71,$72,$73,$76,$78,$7D,$80,$82,$85,$87,$8C,$8D,$8E,$8F,$91 ; $33FD
    DB $92,$93,$94,$96,$98,$9C,$9E,$9F,$A1,$A2,$A5,$A5,$A5,$A6,$A8,$AA ; $340D
    DB $AC,$AD,$AF,$B1,$B3,$B4,$2F,$BB,$BC,$BD,$BD,$BE,$25,$2F,$BF,$C0 ; $341D
    DB $C5,$C7,$C8,$25,$2F,$C9,$CB,$CC,$D1,$D2,$25,$2F,$D3,$D5,$D6,$D7 ; $342D
    DB $14,$25,$2F,$DC,$DE,$DF,$E0,$14,$E1,$2F,$E2,$E4,$E4,$E5,$14,$2F ; $343D
    DB $2F,$E9,$54,$54,$EB,$EC,$2F,$2F,$2F,$2F,$2F,$2F,$2F,$2F,$2F,$D0 ; $344D
    DB $0E,$E0,$07,$B0,$0E,$A0,$07,$90,$0E,$A0,$07,$B0,$07,$C0,$07,$D0 ; $345D
    DB $07,$E0,$07,$00,$1D,$20,$03,$50,$15,$F0,$07,$E0,$0E,$D0,$07,$20 ; $346D
    DB $03,$30,$07,$FF ; $347D

; Per-life progression: original3, original3, random3, then random4 forever.
;900F saturates at3; death0911->4AD2 clears it and the original power-up.
;9060/9838 already belong to the ten primary actor/output pairs at2374/2378.
; Pending ordinary release32D2 now reserves the last four slots (B=5).
; No extra actor record, sprite record, ROM chip, RAM or artwork is allocated.
; Former926E/927E writes are dead: all three angle readers now use actor+06;
; no direct, word-spanning or indexed+0E consumer remains in this source.
SPINNER_SPAWN:
    LD HL,$9070
    LD A,(HL)
    LD L,$80
    OR (HL)
    LD L,$90
    OR (HL)
    JP NZ,$3280
    LD HL,$900F
    LD A,(HL)
    CP 3
    LD IX,$9060
    LD BC,$0400
    LD DE,$0010
    JR NC,SPINNER_FOURTH_SLOT
    INC (HL)
    ADD IX,DE
    DEC B
    LD H,A ; Old count survives native RNG1381's EXX convention.
    JR SPINNER_CHOOSE_ANCHOR
SPINNER_FOURTH_SLOT:
    LD A,(IX+0)
    AND A
    JP NZ,$3280 ; Do not consume the count or touch a busy fourth record.
    LD H,3
SPINNER_CHOOSE_ANCHOR:
    CALL $5D3F ; Sound only after every required record is free; preserves BC/DE/HL.
    BIT 1,H
    LD A,($9001)
    CALL NZ,$1381
    LD L,A
SPINNER_INIT:
    LD A,L
    LD (IX+6),A
    LD (IX+8),$4F
    LD (IX+0),$FE
    LD (IX+9),C ;0/2/3 use ordinary orb handling; only1 can yield power-up.
    LD (IX+10),7
    BIT 1,H
    LD A,C
    JR Z,SPINNER_ENTRY_SHAPE
    LD A,0 ; Preserve BIT's Z flag for the gap test below.
SPINNER_ENTRY_SHAPE:
    LD (IX+7),A
    JR Z,SPINNER_NEXT
    LD A,H
    AND 1
    CALL Z,$1381 ; Third group random gaps; fourth+ return A=1 here.
    DEC A
    AND $1F
    ADD A,64 ; Three:64..95; four:exactly64 angular units (90degrees).
    ADD A,L
    LD L,A
SPINNER_NEXT:
    INC C
    ADD IX,DE
    DJNZ SPINNER_INIT
    XOR A
    LD ($924E),A
    LD ($928E),A
    LD HL,$960E
    INC (HL)
    JP $3500
    ASSERT $ <= $34FE
    DEFS $34FE-$,$00
SPINNER_XOR_BALANCE:
    DB $BE ; Unreachable padding; preserve native XOR34A3-35A2=ED after3551 row folding.
    DEFS $3500-$,$00
    LD A,($9605)
    ADD A,C ; C is the actual initialized group size,3 or4.
    INC BC ;3504=03 remains the player-shot count; BC is dead after this call.
    LD ($9605),A
    RET
    ASSERT $ == $3509

    DB $11,$13,$01,$FF ; $3509
    DB $16,$07,$FF,$CD,$3E,$14,$21,$58,$1C,$01,$00,$00,$97,$86,$23,$10 ; $350D
    DB $FC,$D6,$AD,$C2,$FF,$07,$3A,$1B,$86,$06,$3A,$90,$3C,$32,$2B,$94 ; $351D
    DB $C3,$0B,$08 ; $352D
NOVA_NATIVE_FORMATION_RELEASE:
    LD HL,$902E
    LD A,(HL)
    AND A
    JP NZ,$35CA ; Unchanged native cohort barrier, independent of both hazards.
    DEC (HL)
    LD IX,$9010 ; Native release cadence: previews never hold this allocator.
    ASSERT $ == $353D
    DB $FD,$21,$10,$98,$21,$0D,$96 ; $353D
    LD A,(HL)
    LD B,A
    CP 4
    DB $D2,$DF,$35,$FE,$03 ; $3548
    DB $CC,$F3,$37,$34 ; $354D
    CALL $51D2 ; Fold regular waves onto their identical first-wave pointer row.
    DB $E6,$1F,$87,$87,$80,$21,$52,$51,$D7 ; $3554
    DB $EB ; $355D
    CALL $50C2 ; Same warning transform; reserve two survival center-attack slots.
    NOP
    DB $47,$23,$11,$08,$00,$C5,$3A,$02,$96,$DD,$77 ; $3562
    DB $09,$3C,$32,$02,$96,$CD,$81,$35,$DD,$19,$DD,$19,$FD,$19,$C1,$10 ; $356D
    DB $E9,$C3,$A6,$5C ; $357D

; Same native initializer, with two equivalent zero-store compactions making
; room for the bonus-only delay helper. All regular table data stay unchanged.
NOVA_INITIALIZE_FORMATION_ACTOR:
    CALL TUNE_ACTOR_VECTOR ; Retain each incoming group's own vector and fractions.
    LD (IY+3),A
    LD (IY+0),$FF
    INC HL
    CALL $0474 ; Native wave reflection plus shared angular reversal.
    LD (IX+5),A
    XOR A
    LD (IX+6),A
    LD (IX+7),A
    INC HL
    CALL $048C ; Per-member launch spacing, separate from the shared group window.
    LD (IX+8),A
    XOR A
    LD (IY+1),A
    LD (IY+2),A
    INC HL
    EXX
    CALL $50ED ; Native coordinates, or survival rings by target identity.
    JP $35BB ; Skip the isolated per-player ring-restore setup.
; Called only by the non-active parameter refresh; current C/D fields may
; belong to the other player. Identity and alive/dead state stay unchanged.
    LD HL,$3760 ; $35AF: native destination pairs, unchanged order.
    LD DE,$90BC ; First logical record's +12/+13.
    LD BC,$2448 ; B=36 pairs; C=72 LDI bytes, so no low-byte borrow.
    JP $51B2
    DEFS $35BB-$,0
    LD HL,0x913e ; $35BB
    INC (HL) ; $35BE
    EXX ; $35BF
    LD (IX+0xa),0x0 ; $35C0
    LD (IX+0x0),0xff ; $35C4
    RET ; $35C8
    DB $00 ; $35C9
    ASSERT $ == $35CA

    CALL $50B2 ; Wait on the six entry slots; attackers are independent.
    DB $11,$10,$00 ; $35CD
    NOP
    NOP
    NOP
    NOP
    DB $7E,$A7,$C0,$19,$10,$FA,$AF,$32,$2E ; $35D4
    DB $90,$C9,$3A,$AE,$91,$A7,$20,$36,$AF,$32,$01,$96,$32,$2E,$92,$3A ; $35DD
    DB $1D,$96,$A7,$C2,$0E,$36,$3A,$78,$94,$A7,$C2,$0E,$36,$3A,$5D,$93 ; $35ED
    DB $FE,$04,$38,$03,$32,$1D,$96,$3A,$3E,$90,$A7,$CA,$71,$41,$C3,$23 ; $35FD
    DB $36,$AF,$32,$78,$94,$32,$3E,$90,$32,$01,$96,$C3,$71,$41,$AF,$32 ; $360D
    DB $05,$96,$32,$01,$96,$C9,$3E,$01,$32,$01,$96,$21,$B0,$90,$22,$79 ; $361D
    DB $94,$00,$3E,$00,$32,$7B,$94,$CD,$81,$13,$47,$E6,$07,$4F,$87,$81 ; $362D
    DB $21,$BA,$36,$85,$6F,$30,$01,$24,$5E,$23,$56,$23,$7E,$32,$77,$94 ; $363D
    DB $32,$78,$94,$EB,$78,$0F,$0F,$E6,$03,$D7,$EB ; $364D
    CALL $5399 ; Compose secondary storage alias; replay LD IX,9010.
    NOP
    DB $FD ; $365C
    DB $21,$10,$98,$46,$78,$32,$FE,$91,$32,$3E,$90,$3A,$05,$96,$80,$32 ; $365D
    DB $05,$96,$23,$11,$08,$00,$C5,$CD,$89,$36,$DD,$77,$09,$CD,$F5,$53 ; $366D
    DB $DD,$19,$DD,$19,$FD,$19,$C1,$10,$ED,$C3,$A6,$5C,$D9,$3A,$7B,$94 ; $367D
    DB $47,$2A,$79,$94,$11,$10,$00,$7E,$A7,$28,$04,$04,$19,$18,$F8,$3A ; $368D
    DB $11,$96,$95,$28,$F6,$3A,$15,$96,$95,$28,$F0,$3A,$19,$96,$95,$28 ; $369D
    DB $EA,$19,$22,$79,$94,$04,$78,$32,$7B,$94,$D9,$3D,$C9,$5A,$51,$01 ; $36AD
    DB $6A,$51,$03,$8A,$51,$07,$5A,$51,$01,$6A,$51,$03 ; $36BD
    DB $AA,$51 ; $36C9 | Secondary alias of identical row11.
    DB $0C,$CA ; $36CB
    DB $51,$0F,$5A,$51,$01,$15,$87,$06,$FA,$8B,$0F,$EE,$37,$0F,$83,$01 ; $36CD
    DB $0F,$FA,$B1,$37,$48,$39,$83,$DC,$B1,$48,$47,$9E,$AF,$32,$76,$94 ; $36DD
    DB $32,$3E,$92,$FD,$21,$60,$98,$DD,$21,$B0,$90,$11,$04,$00,$01,$10 ; $36ED
    DB $00,$D9,$21,$60,$37,$00,$3E,$24,$47,$3A,$62,$96,$E6,$01,$20,$29 ; $36FD
    DB $DD,$7E,$05,$3C,$20,$18,$DD,$36,$00,$FF,$7E,$FD,$77,$03,$23,$7E ; $370D
    DB $FD,$77,$00,$FD,$36,$01,$00,$FD,$36,$02,$00,$23,$18,$02,$23,$23 ; $371D
    DB $D9,$FD,$19,$DD,$09,$D9,$10,$D8,$C9,$DD,$7E,$06,$3C,$20,$19,$DD ; $372D
    DB $36,$00,$FF,$79,$86,$FD,$77,$03,$23,$7E,$FD,$77,$00,$23,$FD,$36 ; $373D
    DB $01,$00,$FD,$36,$02,$00,$18,$02,$23,$23,$D9,$FD,$19,$DD,$09,$D9 ; $374D
    DB $10,$D7,$C9,$00,$F0,$40,$F0,$80,$F0,$C0,$F0,$15,$F0,$2A,$F0,$55 ; $375D
    DB $F0,$6A,$F0,$95,$F0,$AA,$F0,$D5,$F0,$EA,$F0,$00,$D8,$15,$D8,$2A ; $376D
    DB $D8,$40,$D8,$55,$D8,$6A,$D8,$80,$D8,$95,$D8,$AA,$D8,$C0,$D8,$D5 ; $377D
    DB $D8,$EA,$D8,$00,$C0,$40,$C0,$80,$C0,$C0,$C0,$15,$C0,$2A,$C0,$55 ; $378D
; Copyright record37A8: destination86DB, color02; native renderer07EF, terminator9E.
; Use the existing post-copyright padding cell for C: same13 cells, no added storage.
; Visible text: copyright symbol + COWNAMI + space +1983. Native C=DC, O=B2, W=B4.
    DB $C0,$6A,$C0,$95,$C0,$AA,$C0,$D5,$C0,$EA,$C0,$DB,$86,$02,$63,$DC ; $379D
; O B2=B1, W B4=2A, blank8E=83, digit1 2C=17 and digit8 E9=E0 are exact glyph aliases.
; Preserve37B5=1A: sound helper5CD4 also borrows this year glyph as its command byte.
    DB $B2,$B4,$47,$EE,$3A,$48,$8E,$2C,$1A,$E9,$73,$9E ; $37AD
    DB $80,$9C ; $37B9 | Exact boot-expanded vector
    DB $80,$9C ; $37BB | Exact boot-expanded vector
    DB $00,$10 ; $37BD | Retired vector row2; overlapping native sum/XOR compensation
    DB $C0,$9C ; $37BF | Exact boot-expanded vector
    DB $18,$BF ; $37C1 | Retired vector row4; overlapping native sum/XOR compensation
    DB $00,$9D ; $37C3 | Exact boot-expanded vector
    DB $40,$9C ; $37C5 | Exact boot-expanded vector
    DB $00,$9D ; $37C7 | Exact boot-expanded vector
    DB $40,$9D ; $37C9 | Exact boot-expanded vector
    DB $40,$9D ; $37CB | Exact boot-expanded vector
    DB $40,$9C ; $37CD | Exact boot-expanded vector
    DB $80,$9C ; $37CF | Exact boot-expanded vector
    DB $80,$9C ; $37D1 | Exact boot-expanded vector
    DB $80,$9C ; $37D3 | Exact boot-expanded vector
    DB $40,$9C ; $37D5 | Exact boot-expanded vector
    DB $00,$9C ; $37D7 | Exact boot-expanded vector
    DB $00,$9C ; $37D9 | Exact boot-expanded vector
    DB $00,$9C ; $37DB | Exact boot-expanded vector
    DB $00,$9C ; $37DD | Exact boot-expanded vector
    DB $80,$9D ; $37DF | Exact boot-expanded vector
    DB $80,$9D ; $37E1 | Exact boot-expanded vector
    DB $80,$9D ; $37E3 | Exact boot-expanded vector
    DB $80,$9D ; $37E5 | Exact boot-expanded vector
    DB $D2,$50,$CD,$31,$38,$CD ; $37E7
    DB $07,$02,$C0,$C3,$0B,$08 ; $37ED
    LD A,($961F) ; Survival has exactly24 arrivals; suppress native reinforcements.
    DB $A7,$C0,$3A,$05,$96,$FE,$07 ; $37F6
    DB $D0,$3E,$01,$32,$3E,$90,$C9,$CD,$EF,$38,$26,$FD,$0E,$C0,$CD,$37 ; $37FD
    DB $3A,$3A,$C2,$0C,$47,$26,$FC,$CD,$37,$3A,$2E,$FE,$C3,$B1,$39,$21 ; $380D
    DB $A6,$40,$D7,$EB,$5E,$23,$56,$23,$23,$7E,$FE,$9E,$C8,$3E,$83,$12 ; $381D
    DB $23,$E7,$18,$F5,$CD,$EF,$38,$3A,$3B,$94,$67,$0E,$C0,$CD,$37,$3A ; $382D
    DB $3A,$FA,$17,$47,$3A,$3B,$94,$3D,$67,$CD,$37,$3A,$3A,$3B,$94,$D6 ; $383D
    DB $02,$6F,$CD,$B1,$39,$FD,$21,$60,$98,$DD,$21,$B0,$90,$3A,$3B,$94 ; $384D
    DB $D6,$03,$67,$0E,$C0,$C3,$38,$39,$3E,$FB,$32,$3B,$94,$CD,$31,$38 ; $385D
    DB $CD,$F3,$22,$11,$00,$04,$FF,$16,$05,$FF,$16,$06,$FF,$3A,$58,$94 ; $386D
    DB $A7,$28,$0B,$11,$09,$01,$3A,$62,$96,$A7,$28,$01,$1C,$FF,$21,$40 ; $387D
    DB $80,$11,$20,$00,$06,$1C,$CD,$B4,$38,$21,$5F,$80,$11,$20,$00,$06 ; $388D
    DB $1C,$CD,$B4,$38,$CD,$2D,$3B,$CD,$0B,$08,$3A,$0C,$96,$A7,$CA,$BA ; $389D
    DB $38,$CD,$C9,$38,$C3,$9A,$08,$CB,$E6,$19,$10,$FB,$C9,$11,$1C,$01 ; $38AD
    DB $FF,$CD,$AD,$08,$3A,$58,$94,$A7,$C8,$C3,$E9,$36 ; $38BD
    CALL $4F3F ; Native stage index=(960B-1) mod24, preserving original tables/text.
    DB $C6 ; $38CC
    DB $01,$E6,$03,$C6,$2C,$5F,$16,$01,$FF ; $38CD
    CALL $4F3F ; Native stage index=(960B-1) mod24, preserving original tables/text.
    DB $FE,$17,$28,$0D ; $38D9
    DB $C6,$01,$0F,$0F,$E6,$07,$C6,$26,$5F,$16,$01,$FF,$C9,$11,$26,$01 ; $38DD
    DB $FF,$C9,$3A,$00,$94,$E6,$01,$20,$07,$DD,$21,$38,$A1,$C3,$01,$39 ; $38ED
    DB $DD,$21,$38,$A3,$FD,$21,$38,$99,$3E,$05,$47,$C9,$21,$65,$94,$35 ; $38FD
; Native on-screen guard3911 checks869B/867B/865B: now O/W/N (B2/B4/47).
; Preserve all ADD/SUB operations and JP NZ07FF; their timing and success result stay exact.
    DB $C0,$11,$E0,$FF,$21,$9B,$86,$AF,$86,$D6,$B2,$19,$86,$D6,$B4,$19 ; $390D
    DB $86,$D6,$47,$C2,$FF,$07,$DD,$2A,$AA,$37,$FD,$2A,$AD,$37,$DD,$7D ; $391D
; Existing ADD A,00 at3930 becomes ADD A,C2 to balance the coupled native sums.
; InputC0 (IX bytes02+63 plus L5B) now yields82/carry1. A is discarded at080B.
; INC942C replaces other flags; caller0F4C clears carry via3804->38EF AND01
; in mode1, or credit AND0F56 in other modes, before a carry use. Timing unchanged.
    DB $DD,$84,$85,$C6,$C2,$00,$00,$00,$C3,$0B,$08,$3A,$22,$12,$47,$2E ; $392D
    DB $26,$11,$04,$00,$DD,$7E,$00,$A7,$20,$19,$FD,$7E,$00,$84,$FE,$18 ; $393D
    DB $DC,$AE,$3A,$FD,$77,$00,$2F,$07,$07,$E6,$03,$C6,$04,$FD,$77,$02 ; $394D
    DB $FD,$75,$01,$FD,$19,$DD,$19,$DD,$19,$DD,$19,$DD,$19,$10,$D5,$C9 ; $395D
    DB $09,$96,$1A,$22,$60,$38,$08,$73,$03,$04,$45,$01,$43,$01,$D2,$09 ; $396D
    DB $9B,$18,$22,$5F,$38,$08,$73,$03,$04,$44,$01,$43,$01,$B4,$50,$2D ; $397D
    DB $70,$11,$80,$15,$FE,$B0,$86,$01,$DC,$7F,$EE,$47,$DC,$0F,$83,$37 ; $398D
    DB $39,$EE,$9D,$0F,$9E,$08,$A0,$16,$24,$5E,$38,$08,$6E,$03,$04,$43 ; $399D
    DB $01,$43,$01,$B4,$DD,$21,$30,$93,$FD,$21,$18,$99,$11,$10,$00,$01 ; $39AD
    DB $04,$00,$26,$80,$D9,$3A,$A3,$00,$47,$D9,$DD,$7E,$00,$A7,$C2,$EF ; $39BD
    DB $39,$FD,$7E,$03,$84,$FD,$77,$03,$FD,$7E,$00,$85,$FE,$18,$DC,$6A ; $39CD
    DB $3A,$FD,$77,$00,$2F,$07,$07,$E6,$03,$C6,$04,$FD,$77,$02,$FD,$36 ; $39DD
    DB $01,$26,$FD,$09,$DD,$19,$D9,$10,$D0,$C9 ; $39ED
    INCLUDE "../scoring/survival-seed.asm"
    DB $2E,$26,$11,$04,$00,$FD ; $3A37
    DB $7E,$03,$C6,$80,$FD,$77,$03,$FD,$7E,$00,$84,$FE,$18,$DC,$AE,$3A ; $3A3D
    DB $FD,$77,$00,$2F,$07,$07,$E6,$03,$C6,$04,$DD,$77,$02,$DD,$77,$22 ; $3A4D
    DB $DD,$75,$01,$DD,$75,$21,$FD,$19,$DD,$19,$10,$D3,$C9,$D9,$3A,$00 ; $3A5D
    DB $94,$67,$0F,$0F,$0F,$84,$FD,$77,$03,$E6,$0F,$C6,$EC,$D9,$C9,$6A ; $3A6D
    DB $86,$05,$47,$0F,$FA,$39,$F5,$47,$0F,$9E,$3A,$F3,$07,$47,$2E,$26 ; $3A7D
    DB $11,$04,$00,$FD,$7E,$00,$84,$FE,$18,$DC,$AE,$3A,$FD,$77,$00,$2F ; $3A8D
    DB $07,$07,$E6,$03,$C6,$04,$FD,$77,$02,$FD,$75,$01,$FD,$19,$10,$E3 ; $3A9D
    DB $C9,$CD,$81,$13,$FD,$77,$03,$E6,$3F,$81,$C9,$FD,$21,$18,$99,$DD ; $3AAD
    DB $21,$18,$A1,$3A,$F8,$09,$47,$11,$04,$00,$CD,$E4,$3A,$FD,$19,$DD ; $3ABD
    DB $19,$10,$F7,$DD,$19,$DD,$19,$FD,$19,$FD,$19,$06,$08,$CD,$E4,$3A ; $3ACD
    DB $DD,$19,$FD,$19,$10,$F7,$C9,$CD,$81,$13,$FD,$77,$00,$0F,$0F,$0F ; $3ADD
    DB $0F,$FD,$77,$03,$C9 ; $3AED
    ASSERT $ == $3AF2
; Seed the same 18 decorative views, only in unoccupied parked slots.
; 1381 uses EXX, so the view pointer and zero in C survive the native
; random draw. 9860..98A7 never crosses a page. No repeated IX += 4.
    LD IX,$90B0
    LD DE,16
    LD HL,$9860
    LD BC,$1200 ; B = native count at 0664, C = zero art fields.
TRAVEL_STAR_SLOT:
    LD A,(IX+0)
    AND A
    JR NZ,TRAVEL_STAR_OCCUPIED
    CALL $1381
    LD (HL),A
    INC L
    LD (HL),C
    INC L
    LD (HL),C
    INC L
    RRCA
    RRCA
    RRCA
    RRCA
    LD (HL),A
    INC L
TRAVEL_STAR_ADVANCE:
    ADD IX,DE
    DJNZ TRAVEL_STAR_SLOT
    RET
TRAVEL_STAR_OCCUPIED:
    LD A,L
    ADD A,4
    LD L,A
    JR TRAVEL_STAR_ADVANCE
    ASSERT $ == $3B1F
    DB $21,$00,$99,$11,$01,$99,$01,$C0,$00,$36,$00,$ED,$B0,$C9 ; $3B1D
    DB $FD,$21,$60,$98,$DD,$21,$B0,$90,$06,$12,$11,$04,$00,$DD,$7E,$00 ; $3B2D
    DB $A7,$20,$04,$FD,$36,$00,$00,$FD,$19,$DD,$19,$DD,$19,$DD,$19,$DD ; $3B3D
    DB $19,$10,$EA,$C9,$01,$3D,$C1,$3D,$C1,$3D,$C1,$3D,$C1,$3D,$81,$3E ; $3B4D
    DB $81,$3E,$41,$3F,$41,$3F,$81,$3B,$41,$3C,$41,$3C,$01,$3D,$01,$3D ; $3B5D
    DB $01,$3D,$01,$3D,$00,$00,$18,$00,$30,$00,$48,$00,$60,$00,$78,$00 ; $3B6D
    DB $90,$00,$A8,$00,$93,$93,$04,$90,$90,$84,$90,$90,$84,$90,$90,$84 ; $3B7D
    DB $8D,$8D,$C4,$90,$90,$C4,$90,$90,$C4,$90,$90,$C4,$94,$94,$04,$8F ; $3B8D
    DB $8F,$C4,$8F,$8F,$C4,$8F,$8F,$C4,$92,$92,$C4,$91,$91,$C4,$91,$91 ; $3B9D
    DB $C4,$91,$91,$C4,$86,$86,$44,$85,$85,$44,$84,$84,$44,$83,$83,$44 ; $3BAD
    DB $82,$82,$44,$83,$83,$C4,$84,$84,$C4,$85,$85,$C4,$94,$94,$44,$91 ; $3BBD
    DB $91,$44,$91,$91,$44,$91,$91,$44,$8E,$8E,$44,$8F,$8F,$44,$8F,$8F ; $3BCD
    DB $C4,$8F,$8F,$C4,$93,$93,$44,$90,$90,$44,$90,$90,$44,$90,$90,$44 ; $3BDD
    DB $8D,$8D,$44,$90,$90,$04,$90,$90,$04,$90,$90,$04,$92,$92,$44,$8F ; $3BED
    DB $8F,$44,$8F,$8F,$44,$8F,$8F,$44,$8C,$8C,$44,$91,$91,$84,$91,$91 ; $3BFD
    DB $84,$91,$91,$84,$8B,$8B,$44,$8A,$8A,$44,$89,$89,$44,$88,$88,$44 ; $3C0D
    DB $87,$87,$44,$88,$88,$C4,$89,$89,$C4,$8A,$8A,$C4,$8C,$8C,$44,$91 ; $3C1D
    DB $91,$84,$91,$91,$84,$91,$91,$84,$8C,$8C,$C4,$8F,$8F,$C4,$8F,$8F ; $3C2D
    DB $C4,$8F,$8F,$C4,$80,$80,$04,$7F,$7F,$84,$7F,$7F,$84,$7F,$7F,$84 ; $3C3D
    DB $7E,$7E,$C4,$7F,$7F,$C4,$7F,$7F,$C4,$7F,$7F,$C4,$80,$80,$04,$7F ; $3C4D
    DB $7F,$84,$7F,$7F,$84,$7F,$7F,$84,$7E,$7E,$C4,$7F,$7F,$C4,$7F,$7F ; $3C5D
    DB $C4,$7F,$7F,$C4,$7A,$7A,$44,$79,$79,$44,$79,$79,$44,$79,$79,$44 ; $3C6D
    DB $78,$78,$C4,$79,$79,$C4,$79,$79,$C4,$79,$79,$C4,$7A,$7A,$44,$79 ; $3C7D
    DB $79,$44,$79,$79,$44,$79,$79,$44,$78,$78,$C4,$79,$79,$C4,$79,$79 ; $3C8D
    DB $C4,$79,$79,$C4,$80,$80,$44,$7F,$7F,$44,$7F,$7F,$44,$7F,$7F,$44 ; $3C9D
    DB $7E,$7E,$44,$7F,$7F,$04,$7F,$7F,$04,$7F,$7F,$04,$80,$80,$44,$7F ; $3CAD
    DB $7F,$44,$7F,$7F,$44,$7F,$7F,$44,$7E,$7E,$44,$7F,$7F,$04,$7F,$7F ; $3CBD
    DB $04,$7F,$7F,$04,$7D,$7D,$44,$7C,$7C,$44,$7C,$7C,$44,$7C,$7C,$44 ; $3CCD
    DB $7B,$7B,$C4,$7C,$7C,$C4,$7C,$7C,$C4,$7C,$7C,$C4,$7D,$7D,$44,$7C ; $3CDD
    DB $7C,$44,$7C,$7C,$44,$7C,$7C,$44,$7B,$7B,$C4,$7C,$7C,$C4,$7C,$7C ; $3CED
    DB $C4,$7C,$7C,$C4,$75,$75,$44,$76,$76,$C4,$76,$76,$C4,$76,$76,$C4 ; $3CFD
    DB $77,$77,$C4,$76,$76,$84,$76,$76,$84,$76,$76,$84,$75,$75,$44,$76 ; $3D0D
    DB $76,$C4,$76,$76,$C4,$76,$76,$C4,$77,$77,$C4,$76,$76,$84,$76,$76 ; $3D1D
    DB $84,$76,$76,$84,$74,$74,$44,$73,$73,$44,$73,$73,$44,$73,$73,$44 ; $3D2D
    DB $72,$72,$44,$73,$73,$C4,$73,$73,$C4,$73,$73,$C4,$74,$74,$44,$73 ; $3D3D
    DB $73,$44,$73,$73,$44,$73,$73,$44,$72,$72,$44,$73,$73,$C4,$73,$73 ; $3D4D
    DB $C4,$73,$73,$C4,$75,$75,$04,$76,$76,$04,$76,$76,$04,$76,$76,$04 ; $3D5D
    DB $77,$77,$44,$76,$76,$44,$76,$76,$44,$76,$76,$44,$75,$75,$04,$76 ; $3D6D
    DB $76,$04,$76,$76,$04,$76,$76,$04,$77,$77,$44,$76,$76,$44,$76,$76 ; $3D7D
    DB $44,$76,$76,$44,$77,$77,$44,$76,$76,$44,$76,$76,$44,$76,$76,$44 ; $3D8D
    DB $75,$75,$44,$76,$76,$C4,$76,$76,$C4,$76,$76,$C4,$77,$77,$44,$76 ; $3D9D
    DB $76,$44,$76,$76,$44,$76,$76,$44,$75,$75,$44,$76,$76,$C4,$76,$76 ; $3DAD
    DB $C4,$76,$76,$C4,$EB,$EA,$34,$ED,$EC,$34,$EF,$EE,$34,$E0,$E1,$F4 ; $3DBD
    DB $E2,$E3,$F4,$E4,$E5,$F4,$E6,$E7,$F4,$E8,$E9,$F4,$FB,$FA,$34,$FD ; $3DCD
    DB $FC,$34,$FF,$FE,$34,$F0,$F1,$F4,$F2,$F3,$F4,$F4,$F5,$F4,$F6,$F7 ; $3DDD
    DB $F4,$F8,$F9,$F4,$C4,$C5,$74,$C2,$C3,$74,$C0,$C1,$74,$BE,$BF,$74 ; $3DED
    DB $BC,$BD,$74,$BE,$BF,$F4,$C0,$C1,$F4,$C2,$C3,$F4,$FA,$FB,$74,$F8 ; $3DFD
    DB $F9,$74,$F6,$F7,$74,$F4,$F5,$74,$F2,$F3,$74,$F0,$F1,$74,$FF,$FE ; $3E0D
    DB $B4,$FD,$FC,$B4,$EA,$EB,$74,$E8,$E9,$74,$E6,$E7,$74,$E4,$E5,$74 ; $3E1D
    DB $E2,$E3,$74,$E0,$E1,$74,$EF,$EE,$B4,$ED,$EC,$B4,$DA,$DB,$74,$D8 ; $3E2D
    DB $D9,$74,$D6,$D7,$74,$D4,$D5,$74,$D2,$D3,$74,$D0,$D1,$74,$DF,$DE ; $3E3D
    DB $B4,$DD,$DC,$B4,$CE,$CF,$74,$CC,$CD,$74,$CA,$CB,$74,$C8,$C9,$74 ; $3E4D
    DB $C6,$C7,$74,$C8,$C9,$F4,$CA,$CB,$F4,$CC,$CD,$F4,$DB,$DA,$34,$DD ; $3E5D
    DB $DC,$34,$DF,$DE,$34,$D0,$D1,$F4,$D2,$D3,$F4,$D4,$D5,$F4,$D6,$D7 ; $3E6D
    DB $F4,$D8,$D9,$F4,$63,$62,$34,$65,$64,$34,$67,$66,$34,$58,$59,$F4 ; $3E7D
    DB $5A,$5B,$F4,$5C,$5D,$F4,$5E,$5F,$F4,$60,$61,$F4,$73,$72,$34,$75 ; $3E8D
    DB $74,$34,$77,$76,$34,$68,$69,$F4,$6A,$6B,$F4,$6C,$6D,$F4,$6E,$6F ; $3E9D
    DB $F4,$70,$71,$F4,$3C,$3D,$74,$3A,$3B,$74,$38,$39,$74,$36,$37,$74 ; $3EAD
    DB $34,$35,$74,$36,$37,$F4,$38,$39,$F4,$3A,$3B,$F4,$72,$73,$74,$70 ; $3EBD
    DB $71,$74,$6E,$6F,$74,$6C,$6D,$74,$6A,$6B,$74,$68,$69,$74,$77,$76 ; $3ECD
    DB $B4,$75,$74,$B4,$62,$63,$74,$60,$61,$74,$5E,$5F,$74,$5C,$5D,$74 ; $3EDD
    DB $5A,$5B,$74,$58,$59,$74,$67,$66,$B4,$65,$64,$B4,$52,$53,$74,$50 ; $3EED
    DB $51,$74,$4E,$4F,$74,$4C,$4D,$74,$4A,$4B,$74,$48,$49,$74,$57,$56 ; $3EFD
    DB $B4,$55,$54,$B4,$46,$47,$74,$44,$45,$74,$42,$43,$74,$40,$41,$74 ; $3F0D
    DB $3E,$3F,$74,$40,$41,$F4,$42,$43,$F4,$44,$45,$F4,$53,$52,$34,$55 ; $3F1D
    DB $54,$34,$57,$56,$34,$48,$49,$F4,$4A,$4B,$F4,$4C,$4D,$F4,$4E,$4F ; $3F2D
    DB $F4,$50,$51,$F4,$E3,$E2,$14,$E5,$E4,$14,$E5,$E4,$14,$E5,$E4,$14 ; $3F3D
    DB $DE,$DF,$D4,$E0,$E1,$D4,$E0,$E1,$D4,$E0,$E1,$D4,$EB,$EA,$14,$ED ; $3F4D
    DB $EC,$14,$ED,$EC,$14,$ED,$EC,$14,$E6,$E7,$D4,$E8,$E9,$D4,$E8,$E9 ; $3F5D
    DB $D4,$E8,$E9,$D4,$CA,$CB,$54,$C8,$C9,$54,$C6,$C7,$54,$C4,$C5,$54 ; $3F6D
    DB $C2,$C3,$54,$C4,$C5,$D4,$C6,$C7,$D4,$C8,$C9,$D4,$EA,$EB,$54,$E8 ; $3F7D
    DB $E9,$54,$E8,$E9,$54,$E8,$E9,$54,$E6,$E7,$54,$ED,$EC,$94,$ED,$EC ; $3F8D
    DB $94,$ED,$EC,$94,$E2,$E3,$54,$E0,$E1,$54,$E0,$E1,$54,$E0,$E1,$54 ; $3F9D
    DB $DE,$DF,$54,$E5,$E4,$94,$E5,$E4,$94,$E5,$E4,$94,$DA,$DB,$54,$D8 ; $3FAD
    DB $D9,$54,$D8,$D9,$54,$D8,$D9,$54,$D6,$D7,$54,$DD,$DC,$94,$DD,$DC ; $3FBD
    DB $94,$DD,$DC,$94,$D4,$D5,$54,$D2,$D3,$54,$D0,$D1,$54,$CE,$CF,$54 ; $3FCD
    DB $CC,$CD,$54,$CE,$CF,$D4,$D0,$D1,$D4,$D2,$D3,$D4,$DB,$DA,$14,$DD ; $3FDD
    DB $DC,$14,$DD,$DC,$14,$DD,$DC,$14,$D6,$D7,$D4,$D8,$D9,$D4,$D8,$D9 ; $3FED
    DB $D4,$D8,$D9 ; $3FFD
    ASSERT $ == $4000
