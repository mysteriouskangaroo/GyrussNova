; Konami Gyruss (1983): physical gyrussk.3, maincpu $4000-$5FFF.
; Partial instruction reconstruction with reviewed labels; unknown storage remains DB.
; Source-built analysis only. See GAME_RULE_TRACES.md and tools/analysis-labels.tsv.
    INCLUDE "../capacity/addresses.asm"
    INCLUDE "../encounter/addresses.asm"
    ORG $4000
    DB $D4,$0E,$00,$FD,$46,$03,$7C,$90,$FE,$80,$38,$04,$ED,$44,$CB,$C1 ; $4000
    DB $57,$FD,$46,$00,$7D,$90,$FE,$80,$38,$04,$ED,$44,$CB,$C9,$5F,$2E ; $4010
    DB $00,$92,$28,$71,$30,$04,$CB,$D1,$18,$07,$62,$CD,$73,$40,$C3,$36 ; $4020
    DB $40,$63,$5A,$CD,$73,$40,$79,$21,$9E,$40,$DF,$78,$0F,$0F,$E6,$1F ; $4030
    DB $CB,$6E,$28,$05,$47,$3A,$4C,$15,$90,$86,$DD,$77,$04,$C9,$CD,$04 ; $4040
    DB $38,$CD,$F2,$3A,$3E,$5A,$32,$65,$94,$CD,$86,$1B,$06,$00,$21,$ED ; $4050
;2E37's recalculated sum operand also participates in this native XOR.
;Keep the loop and JP NZ0192 failure path; expected D9+27 wraps to zero.
    DB $2D,$97,$AE,$23,$10,$FC,$C6,$27,$C2,$92,$01,$3E,$FB,$32,$3B,$94 ; $4060
    DB $C3,$0B,$08,$3A,$61,$06,$47,$AF,$ED,$6A,$7C,$38,$03,$BB,$38,$03 ; $4070
    DB $93,$67,$AF,$3F,$10,$F2,$45,$C9,$63,$39,$00,$AA,$00,$2A,$10,$15 ; $4080
    DB $F0,$15,$E0,$0A,$FF,$21,$6D,$41,$79,$CF,$DD,$77,$04,$C9,$20,$40 ; $4090
    DB $C0,$A0,$00,$60,$E0,$80,$A8,$37,$FF,$10,$D2,$36,$A9,$42,$73,$43 ; $40A0
    DB $9D,$26,$3A,$0B,$98,$44,$E8,$1A,$B5,$1D,$FD,$46,$8A,$1E,$DA,$0C ; $40B0
    DB $2D,$46,$E8,$1A,$32,$1E,$FE,$47,$10,$08,$DB,$25,$73,$10,$90,$39 ; $40C0
    DB $2B,$15,$B1,$30,$F1,$01,$D0,$2F,$19,$1F,$5B,$24,$34,$14,$42,$30 ; $40D0
    DB $DA,$12,$40,$0F,$24,$05,$7C,$3A,$31,$41,$CA,$4B,$1D,$14,$B1,$4D ; $40E0
    DB $62,$16 ; $40F0
    DW $3A7C,$4131,$4BCA,$141D,$4DB1,$1662 ; $26..2B reuse $20..25
    DW $2AAF
    DB $E7,$19,$8D,$08,$3A,$00,$C1,$2F,$CB,$47,$C4,$C2,$5D,$06,$00,$21 ; $4100
    DB $70,$01,$AF,$86,$2B,$10,$FC,$C6,$F7,$C2,$2B,$15,$CD,$D6,$01,$C3 ; $4110
    DB $0B,$08 ; $4120
    INCLUDE "../progression/table.asm"
    DB $0A,$87,$06,$F5,$6D,$EE,$47,$F5,$37,$83,$9E,0,$00,$00,$00 ; $4131
    DB $50,$00,$00,$00,$01,$00,$00,$02,$00,$00,$03,$00,$00,$04,$00,$00 ; $4140
    DB $05,$00,$00,$06,$00,$00,$07,$00,$00,$08,$00,$00,$09,$00,$00,$10 ; $4150
    DB $00,$00,$15,$00,$00,$20,$00,$00,$25,$00,$00,$30,$00,$20,$60,$E0 ; $4160
    DB $A0 ; $4170
    CALL $5074 ; Start a fresh burst and restore destinations at each phase or life.
    DB $47,$3A,$44,$94,$FE,$04,$38,$01,$04,$78,$87,$00 ; $4174
    DB $87,$21,$DF,$41,$DF,$EB,$21,$0E,$90,$7E,$FE,$02,$38,$03,$3E,$01 ; $4180
    DB $00,$34,$EB,$D7 ; $4190
    INCLUDE "../progression/load.asm"
    INCLUDE "../progression/parameter-pairs.asm"
    INCLUDE "../warnings/direction.asm"
    DB $06,$06,$00,$0E,$21,$51,$42,$3A,$00,$94,$0F,$0F,$0F,$E6,$03 ; $4250
    DB $CF,$21,$70,$82,$11,$E0,$FF,$06,$0C,$77,$19,$10,$FC,$3E,$FD,$32 ; $4260
    DB $3B,$94,$CD,$31,$38,$21,$65,$94,$35,$C0,$0E,$00,$21,$83,$46,$3A ; $4270
    DB $2B,$94,$96,$23,$0D,$20,$FB,$D6,$E9,$32,$2B,$94,$CD,$A0,$15,$D2 ; $4280
    DW $42A3 ; JP NC, initials
    LD A,11
    LD ($942C),A
    LD A,($9609)
    CP 96
    JP Z,$01D6 ; Clear, then show the scores even below fifth place.
    JP $3EFB ; Native loss, skip initials and resume as usual.
    DEFS $42A3-$,0
    ASSERT $ == $42A3
    DB $CD,$D6,$01,$C3,$0B,$08,$F7,$86,$06,$EE,$47,$01,$83 ; $42A3
    DB $39,$6D,$A7,$83,$39,$7F,$48,$37,$83,$9D,$EE,$3A,$0F,$9E,$0F,$64 ; $42B0
    DB $1E,$14,$74,$38,$04,$64,$02,$02,$00,$00,$48,$00,$00,$0F,$64,$1E ; $42C0
    DB $18,$6C,$38,$05,$A0,$02,$03,$00,$00,$47,$00,$00 ; $42D0
    INCLUDE "../scoring/lives-display.asm"
    DB $0E,$78,$1E,$1C,$68,$38,$07,$8C ; $4338
    DB $03,$04,$60,$01,$45,$00,$00,$D8,$15,$D0,$0F,$C0,$15,$B0,$0A,$A0 ; $4340
    DB $0A,$90,$0A,$80,$1A,$90,$07,$B0,$07,$D0,$0E,$E0,$20,$F0,$20,$00 ; $4350
    DB $2A,$E0,$15,$FF,$0E,$78,$1E,$1C,$68,$38,$07,$8C,$03,$04,$60,$01 ; $4360
    DB $45,$01,$F0,$60,$86,$1D,$7F,$48,$45,$37,$DC,$B1,$6D,$0F,$9E,$0D ; $4370
    DB $82,$1E,$1E,$66,$38,$08,$87,$03,$04,$50,$01,$44,$01,$F0,$0C,$87 ; $4380
    DB $1E,$20,$64,$38,$08,$82,$03,$04,$50,$01,$44,$01,$F0,$83,$04,$83 ; $4390
    DB $04,$83,$04,$83,$04,$83,$04,$83,$04,$83,$04,$CF,$04,$06,$04,$0C ; $43A0
    DB $04,$B8,$04,$83,$04,$83,$04,$0E,$04,$81,$04,$2B,$04,$5C,$04,$4D ; $43B0
    DB $04,$83,$04,$57,$04,$8A,$04,$69,$04,$1D,$04,$CE,$04,$09,$04,$EF ; $43C0
    DB $04,$83,$04,$83,$04,$83,$04,$83,$04,$83,$04,$83,$04,$83,$04,$83 ; $43D0
    DB $04,$83,$04,$83,$04,$0B,$91,$1D,$20,$62,$38,$08,$78,$03,$04,$47 ; $43E0
    DB $01,$43,$01,$D2,$AF,$32,$FD,$A7,$CD,$CB,$0E,$CD,$88,$5C,$CD,$D4 ; $43F0
    DB $5D,$CD,$D6,$01,$0E,$00,$21,$09,$4C,$3A,$2C,$94,$96,$23,$0D,$20 ; $4400
    DB $FB,$EE,$02,$32,$2C,$94,$C3,$0B,$08,$0A,$91,$1C,$20,$62,$38,$08 ; $4410
    DB $78,$03,$04,$46,$01,$43,$01,$D2,$08,$A5,$14,$24,$5D,$38,$08,$64 ; $4420
    DB $03,$04,$42,$01,$42,$01,$B4,$08,$AA,$14,$25,$5C,$38,$08,$5A,$03 ; $4430
    DB $05,$41,$01,$42,$01,$96,$0A,$40,$02,$01,$40,$03,$07,$40,$02,$0D ; $4440
    DB $40,$03,$13,$40,$02,$19,$40,$03,$1F,$40,$02,$25,$40,$03,$2B,$40 ; $4450
    DB $02,$31,$40,$03,$37,$08,$AF,$14,$25,$5B,$38,$08,$50,$03,$05,$40 ; $4460
    DB $01,$41,$01,$96,$67,$FE,$67,$FE,$4D,$FE,$34,$FE,$1A,$FE,$1A,$FE ; $4470
    DB $1A,$FE,$1A,$FE,$00,$FE,$00,$FE,$00,$FE,$00,$FE,$00,$FE,$00,$FE ; $4480
    DB $00,$FE,$00,$FE,$00,$FE,$00,$FE,$5F,$85,$0D,$DC,$6D,$0F,$01,$48 ; $4490
    DB $39,$9E ; $44A0
    DB $C0,$9C ; $44A2 | Exact boot-expanded vector
    DB $C0,$9C ; $44A4 | Exact boot-expanded vector
    DB $00,$9D ; $44A6 | Exact boot-expanded vector
    DB $40,$9D ; $44A8 | Exact boot-expanded vector
    DB $00,$9C ; $44AA | Exact boot-expanded vector
    DB $00,$9C ; $44AC | Exact boot-expanded vector
    DB $80,$9D ; $44AE | Exact boot-expanded vector
    DB $80,$9D ; $44B0 | Exact boot-expanded vector
    DB $80,$9D ; $44B2 | Exact boot-expanded vector
    DB $80,$9D ; $44B4 | Exact boot-expanded vector
    DB $80,$9D ; $44B6 | Exact boot-expanded vector
    DB $80,$9D ; $44B8 | Exact boot-expanded vector
    DB $C0,$9D ; $44BA | Exact boot-expanded vector
    DB $C0,$9D ; $44BC | Exact boot-expanded vector
    DB $C0,$9D ; $44BE | Exact boot-expanded vector
    DB $C0,$9D ; $44C0 | Exact boot-expanded vector
    DB $C0,$9D ; $44C2 | Exact boot-expanded vector
    DB $C0,$9D ; $44C4 | Exact boot-expanded vector
    DB $40,$FD,$40,$FD,$40,$FD,$40,$FD,$40,$FD ; $44C6
    DB $00,$FD,$E0,$FC,$E0,$FC,$C0,$FC,$B0,$FC,$B0,$FC,$90,$FC,$88,$FC ; $44D0
    DB $80,$FC,$70,$FC,$70,$FC,$60,$FC,$50,$FC,$50,$FC,$3A,$00,$94,$E6 ; $44E0
    DB $0F,$FE,$02,$C0,$3A,$01,$90,$C6,$10,$32,$06,$90,$C6,$E0,$32,$07 ; $44F0
    DB $90,$C6,$30,$32,$08,$90,$C6,$C0,$32,$09,$90,$C6,$50,$32,$0A,$90 ; $4500
    DB $C6,$A0,$32,$0B,$90,$C9,$3A,$AE,$91,$A7,$C0,$3A,$4E,$91,$A7,$C8 ; $4510
    LD HL,$915E
    LD A,(HL)
    AND A
    JR NZ,$4579
    ; Keep all three launch checks in order. The old two five-byte
    ; reservations are unreachable. Leave the 4569 integrity sum intact.
    LD A,($906E)
    AND A
    RET NZ
    LD A,($9E20)
    AND A
    RET NZ
    LD A,($9000)
    INC A
    RET NZ
    JR $4540
    ; The launch check jumps over this one-time warning lookup.
    ASSERT $ == $4538
ENTRY_ICON_BANK:
    LD E,A
    LD A,($91AE) ; 00 combat, 33 chance. Banks are exactly $10 apart.
    AND $10
    ADD A,E
    RET
    ASSERT $ == $4540
    DB $35,$DD,$21,$20,$9E,$FD,$21,$90,$9E,$DD,$35,$00,$CD,$93,$2C,$21 ; $4540
    DB $06,$90,$3A,$00,$94,$07,$07,$E6,$01,$28,$01,$2C,$7E,$FD,$77,$03 ; $4550
    DB $3A,$F8,$24,$FD,$77,$00,$CD,$A3,$45,$21,$5E,$05,$AF,$06,$80,$96 ; $4560
    DB $23,$10,$FC,$C6,$9F,$32,$2C,$94,$C9,$CD,$E6,$5C,$DD,$21,$20,$9E ; $4570
    DB $FD,$21,$90,$9E,$DD,$36,$00,$FF,$3A,$0A,$96,$E6,$1F,$21,$C6,$44 ; $4580
    DB $D7,$FD,$66,$00,$DD,$6E,$03,$19,$FD,$74,$00,$DD,$75,$03,$7C,$FE ; $4590
    DB $20,$38,$4B ; $45A0
    ASSERT $ == $45A3
    ; Radius selects one of eight glyph/color pairs on page 46.
    RRCA
    RRCA
    RRCA
    RRCA
    AND $0E
    ADD A,$0A
    LD L,A
    LD H,$46
    LD A,(HL)
    LD (IY+1),A
    LD B,A
    INC L
    LD A,(HL)
    LD (IY+2),A
    BIT 4,A
    RET Z
    LD (IY+6),A
    INC B
    LD (IY+5),B
    LD HL,$9000
    LD A,(HL)
    INC A
    RET NZ
    INC L
    LD A,(HL)
    SUB (IY+3)
    ADD A,4
    CP 9
    RET NC
    LD A,$28
    SUB (IY+0)
    ADD A,4
    CP 9
    RET NC
    DEC L
    LD (HL),$F0
    RET
    ASSERT $ == $45E0
    DB $3E,$FC,$32,$3B,$94,$CD,$31,$38,$CD,$D6,$01,$C3,$0B,$08,$DD,$36 ; $45E0
    DB $00,$00,$FD,$36,$00,$00,$AF,$32,$5E,$91,$C3,$D5,$96,$47,$3A,$44 ; $45F0
    DB $94,$87,$87,$D6,$0C,$80,$32,$6E,$90,$C9,$70,$D8,$70,$D8,$6E,$D8 ; $4600
    DB $6C,$D8,$6A,$C8,$69,$C8,$68,$C8,$68,$C8,$60,$51,$80,$10,$60,$06 ; $4610
    DB $50,$02,$40,$05,$20,$02,$00,$1A,$E8,$1A,$DA,$2A,$FF,$5F,$85,$06 ; $4620
    DB $93,$6D,$0F,$0F,$83,$FA,$8B,$EE,$A7,$9E ; $4630

; Spinner approach: countdown79; kind0/1/2 enter around saved player angle926E; polar orbit70.
    LD A,(IX+0x8) ; $463A
    AND A ; $463D
    JP Z,0x470a ; $463E
    INCLUDE "../progression/approach-policy.asm"
    ASSERT $ == $4644
    LD B,A ; $4644
    LD A,(IX+0x7) ; $4645 | Entry shape is independent of scoring/power-up kind.
    RST 0x0030 ; $4648
    DB $4F ; $4649
    DB $46 ; $464A
    DB $68 ; $464B
    DB $46 ; $464C
    DB $86 ; $464D
    DB $46 ; $464E
    LD A,(IX+6) ; $464F | Per-ball circle angle; opening groups retain926E.
    LD (IY+0x3),A ; $4652
    LD A,(0x9400) ; $4655
    LD H,A ; $4658
    LD A,B ; $4659
    BIT 0x0,H ; $465A
    JR NZ,0x4660 ; $465C
    NEG ; $465E
    ADD A,0x70 ; $4660
    LD (IY+0x0),A ; $4662
    JP 0x46a3 ; $4665
    LD A,B ; $4668
    SRA A ; $4669
    INCLUDE "../progression/angle-policy.asm"
    JP 0x46a3 ; $4683
    LD A,B ; $4686
    SRA A ; $4687
    NEG ; $4689
    ADD A,0x70 ; $468B
    LD (IY+0x0),A ; $468D
    LD A,(IX+6) ; $4690 | Per-ball circle angle; opening groups retain926E.
    LD C,A ; $4693
    LD A,(0x9400) ; $4694
    LD H,A ; $4697
    LD A,B ; $4698
    BIT 0x0,H ; $4699
    JR NZ,0x469f ; $469B
    NEG ; $469D
    ADD A,C ; $469F
    LD (IY+0x3),A ; $46A0
    LD HL,0x46f8 ; $46A3
    LD A,B ; $46A6
    RRCA ; $46A7
    RRCA ; $46A8
    RRCA ; $46A9
    RRCA ; $46AA
    AND 0x7 ; $46AB
    RST 0x0008 ; $46AD
    LD (IY+0x1),A ; $46AE
    LD (IY+0x2),0x8 ; $46B1
    RET ; $46B5
    DB $3E,$01,$32,$FF,$A7,$3A,$C9,$25,$32,$0B ; $46B6
    DB $96,$CD,$EA,$4C,$11,$00,$01,$FF,$1C,$FF,$1C,$FF,$1C,$FF,$11,$04 ; $46C0
    DB $01,$FF,$1C,$FF,$06,$00,$21,$A3,$34,$97,$AE,$23,$10,$FC,$C6,$13 ; $46D0
    DB $C2,$EA,$04,$3A,$40,$94,$A7,$20,$04,$11,$07,$01,$FF,$16,$07,$FF ; $46E0
    DB $3E,$B4,$32,$65,$94,$C3,$0B,$08,$27,$28,$28,$29,$29,$6D,$86,$0D ; $46F0
    DB $FA,$8B,$EE,$A7,$0F,$6D,$83,$8F,$83,$9E,$DD,$36,$08,$18,$DD,$36 ; $4700
    DB $0A,$08,$C9 ; $4710

    INCLUDE "../progression/orbit-policy.asm"
    ASSERT $ == $474F
    DB $DD
    DB $36,$0A,$09,$DD,$36,$00,$FF,$DD,$36,$01,$C0,$DD,$36,$07,$07,$DD ; $4750
    DB $36,$06,$00,$DD,$36,$05,$05,$DD,$7E,$09,$FE,$01,$28,$05,$DD,$36 ; $4760
    DB $09,$2C,$C9,$3A,$0E,$93,$A7,$20,$F5,$DD,$36,$09,$28,$C9,$21,$AE ; $4770
    DB $93,$34,$3A,$00,$90,$3C,$20,$5B,$FD,$7E,$00,$FE,$20,$38,$4B ; $4780
    INCLUDE "../progression/depart-policy.asm"
    ASSERT $ == $47C0
    DB $CD,$CB,$4E,$CD,$B3,$2B,$DD,$7E,$09,$FE,$28,$28,$03,$C3,$4B,$30 ; $47C0
    DB $3A,$0E,$93,$A7,$CA,$C4,$30,$C3,$4B,$30,$FD,$36,$00,$00,$DD,$36 ; $47D0
    DB $00,$00,$C9,$DD,$36,$01,$C0,$DD,$36,$0A,$04,$18,$D9,$C0,$D0,$E0 ; $47E0
    DB $F0,$00,$10,$20,$30,$40,$50,$60,$70,$80,$90,$A0,$B0,$FF
    ASSERT $ == $47FE
    ; LIFE EVERY 25000 PTS
    DB $16,$87,$05,$8B,$48,$93,$0F,$83,$0F,$AE,$0F,$6D,$A7,$83,$8F,$76,$6E,$6E,$6E,$83,$FA,$39,$37,$9E
    DB $3A,$BE,$92,$A7,$C2,$BA,$48,$3A,$05,$96
    ASSERT $ == $4820
    DB $A7,$C8,$3A,$DE,$92,$A7,$C8,$3A,$CE,$92,$A7,$C0,$3A,$10,$96,$FE ; $4820
    DB $03,$D8,$DD,$2A,$11,$96,$FD,$2A,$13,$96,$FD,$36,$00,$FF,$DD,$36 ; $4830
    DB $01,$FF,$DD,$36,$04,$00,$DD,$36,$0B,$00,$DD,$36,$0C,$1E,$DD,$36 ; $4840
    DB $0D,$C0,$CD,$E0,$96,$07,$07,$E6,$01,$4F,$21,$0A,$90,$06,$00,$09 ; $4850
    DB $7E,$32,$2E,$93,$CD,$76,$9A,$00,$00,$CD,$1C,$4B,$DD,$2A,$15,$96 ; $4860
    DB $FD,$2A,$17,$96,$DD,$36,$01,$FF,$DD,$36,$04,$01,$DD,$36,$0B,$00 ; $4870
    DB $DD,$36,$0C,$1E,$DD,$36,$0D,$C0,$FD,$36,$00,$FF,$3A,$2E,$93,$CD ; $4880
    DB $F3,$9A,$00,$00,$CD,$1C,$4B,$DD,$2A,$19,$96,$FD,$2A,$1B,$96,$FD ; $4890
    DB $36,$00,$FF,$DD,$36,$01,$FF,$DD,$36,$04,$02,$3E,$FF,$32,$BE,$92 ; $48A0
    DB $3A,$50,$30,$32,$FE,$92,$C3,$1C,$5D,$C9,$DD,$2A,$11,$96,$FD,$2A ; $48B0
    DB $13,$96,$CD,$54,$49,$FD,$7E,$00,$32,$3E,$93,$DD,$2A,$15,$96,$FD ; $48C0
    DB $2A,$17,$96,$CD,$54,$49,$DD,$2A,$19,$96,$FD,$2A,$1B,$96,$3A,$FE ; $48D0
    DB $92,$FE,$02,$38,$4E,$CD,$1C,$4B,$FD,$CB,$01,$E6,$3A,$00,$90,$3C ; $48E0
    DB $20,$08,$3A,$00,$94,$E6,$07,$20,$07,$3A,$00,$90,$3C,$CC,$04,$5D ; $48F0
    ASSERT $ == $4900
    CALL TUNE_BEAM_SWEEP
    JR $4911 ; Skip former 14 NOPs and retain the exact sweep continuation.
    ASSERT $ == $4905
    INCLUDE "../progression/straight-policy.asm"
    DEFS $4911-$,0
    ASSERT $ == $4911
    DB $3A,$3E,$93,$FD,$77,$00,$FE,$30,$D0,$FE,$20,$D8,$3A,$00,$90 ; $4911
    DB $3C,$C0,$3A,$01,$90,$FD,$96,$03,$C6,$09,$FE,$13,$D0,$3E,$F0,$32 ; $4920
    DB $00,$90,$C9,$DD,$36,$01,$00,$FD,$36,$00,$00,$C9,$6F,$FA,$48,$82 ; $4930
    DB $77,$FB,$48,$82,$7F,$FC,$48,$73,$87,$00,$00,$73,$87,$FD,$48,$72 ; $4940
    DB $8F,$00,$00,$72
    ASSERT $ == $4954
    LD A,(IX+1)
    AND A
    RET Z
    INC A
    JP NZ,$4A37
    LD A,(IY+0)
    CP $20
    JR C,$49B0
    LD H,A
    LD L,(IX+3)
    LD DE,$FEC0
    ADD HL,DE
    LD (IY+0),H
    LD (IX+3),A ; The next low byte is the PREVIOUS radius, as at 4976.
; Select the endpoint color mask before drawing. Write the final color
; once and retain the original fractional motion and swept hit tests.
    LD D,H
    LD A,(IX+4)
    DEC A
    JR NZ,BEAM_DRAW ; E still holds C0 from the radius step.
    LD E,0
BEAM_DRAW:
    CALL BEAM_MASKED_ART
    LD A,D
    CP $30
    JR NC,$49B7
    CP $20
    RET C
    LD A,($9001)
    SUB (IY+3)
    ADD A,6
    CP 13
    RET NC
    LD A,$F0
    LD ($9000),A
    JR $49A4
    ASSERT $ == $4998
    INCLUDE "../progression/pair-chance-policy.asm"
    ASSERT $ == $49A4
    LD (IX+1),$20
    LD HL,($961B)
    LD (HL),0
    JP $5D22
    DB $21,$FE,$92,$35,$C3,$86,$4A,$3A,$00,$94,$E6,$01,$47,$DD,$7E,$04 ; $49B0
    DB $B8,$C0,$21,$00,$93,$11,$00,$99,$CD,$DE,$49,$A7,$C0,$21,$10,$93 ; $49C0
    DB $11,$08,$99,$CD,$DE,$49,$A7,$C0,$21,$20,$93,$11,$10,$99,$7E,$FE ; $49D0
    DB $FE,$38,$52,$3D,$28,$02,$18,$31,$EB,$7E,$FD,$96,$00,$FE,$0C,$30 ; $49E0
    DB $44,$2C,$2C,$2C,$7E,$FD,$96,$03,$C6,$04,$FE,$09,$30,$37,$EB,$36 ; $49F0
    DB $F0,$C3,$A4,$49,$C3,$70,$23,$01,$00,$04,$16,$02,$72,$23,$0B,$79 ; $4A00
    DB $B0,$20,$F9,$32,$00,$C0,$C3,$54,$58,$EB,$7E,$FD,$96,$00,$FE,$0C ; $4A10
    DB $30,$13,$2C,$2C,$2C,$7E,$FD,$96,$03,$C6,$05,$FE,$10,$30,$06,$EB ; $4A20
    DB $36,$F0,$C3,$A4,$49,$AF,$C9,$DD,$35,$01,$28,$42,$FD,$7E,$02,$FE ; $4A30
    DB $48,$C8,$FE,$88,$C8,$3A,$00,$94,$E6,$07,$FD,$77,$02,$DD,$5E,$02 ; $4A40
    DB $FD,$56,$00,$21,$70,$FF,$19,$DD,$75,$02,$FD,$74,$00,$DD,$7E,$01 ; $4A50
    DB $FE,$10,$28,$16,$FE,$1F,$C0,$06,$01,$FD,$7E,$00,$07,$07,$E6,$03 ; $4A60
    DB $87,$80,$21,$B3,$4A,$CF,$FD,$77,$01,$C9,$06,$00,$18,$EB,$21,$FE ; $4A70
    DB $92,$35,$11,$03,$04,$FF,$CD,$16,$5D,$DD,$36,$00,$00,$DD,$36,$01 ; $4A80
    DB $00,$FD,$36,$00,$00,$FD,$36,$03,$00,$3A,$FE,$92,$A7,$C0,$CD,$DB ; $4A90
    DB $A7,$00,$00,$00,$AF,$32,$BE,$92,$2A,$17,$96,$36,$00,$2A,$13,$96 ; $4AA0
    DB $36,$00,$C9,$64,$65,$65,$66,$66,$67,$67,$67 ; $4AB0
    INCLUDE "../warnings/draw.asm"
    DB $0C,$8C,$1E,$20,$64,$38 ; $4ADA
    DB $08,$82,$03,$04,$48,$01,$44,$01,$D2 ; $4AE0
    ASSERT $ == $4AE9
    DB $9D,$B1,$83,$39,$B1,$83 ; GO TO
    DB $39,$7F,$0F,$83,$9E ; THE + space, shared by both caption styles
    DB $00,$00,$01,$00,$00,$D7,$D3,$B1,$00,$88,$00,$00,$00,$47,$D3,$EE,$00,$84,$00,$00,$00,$3A,$D3,$48,$00,$65,$00,$00,$00,$B1,$D3,$B1,$00,$43,$00,$00,$00,$6D,$A7,$B1 ; $4AF4
    ASSERT $ == $4B1C
    LD E,0
BEAM_MASKED_ART:
    LD A,(IY+3)
    RLCA
    RLCA
    LD B,A
    AND 3
    LD HL,$4B44
    RST $08
    XOR E
    LD (IY+2),A
    LD A,(IY+0)
    RRCA
    RRCA
    RRCA
    AND $18
    LD C,A
    LD A,B
    RLCA
    RLCA
    AND 7
    ADD A,C
    ; RST $08 above selected a color on page 4B. The complete glyph
    ; table also fits that page, so only the low byte needs indexing.
    ADD A,$48
    LD L,A
    LD A,(HL)
    JP $2D42 ; Same glyph store and return.
    ASSERT $ == $4B44
    DB $A8,$E8,$68,$28,$0F,$0E,$0D,$0C,$0B,$0C,$0D,$0E ; $4B40
    DB $0A,$09,$08,$07,$06,$07,$08,$09,$05,$04,$04,$04,$03,$04,$04,$04 ; $4B50
    DB $02,$01,$01,$01,$00,$01,$01,$01 ; $4B60
    CALL $4F3F ; Native stage index=(960B-1) mod24, preserving original tables/text.
    DB $0F,$0F,$E6,$07,$F7 ; $4B6B
    DB $BD,$4B,$D6,$4B,$9F,$4C,$BA,$4C,$CA,$4C,$EA,$4C,$3A,$69,$96,$A7 ; $4B70
    DB $CA,$4C,$0F,$3A,$00,$94,$47,$E6,$1F,$C0,$3A,$69,$96,$A7,$C8,$3A ; $4B80
    DB $2C,$94,$FE,$04,$D8,$FE,$08,$38,$02,$BF,$D8,$3A,$62,$96,$E6,$01 ; $4B90
    DB $28,$0B,$1E,$06,$CB,$68,$28,$10,$16,$01,$C3,$38,$00,$1E,$05,$CB ; $4BA0
    DB $68,$28,$05,$16,$01,$C3,$38,$00,$16,$03,$C3,$38,$00,$21,$68,$11 ; $4BB0
    DB $3A,$01,$16,$47,$11,$40,$98,$C3,$04,$4D,$0A,$87,$01,$37,$EE,$39 ; $4BC0
    DB $F5,$6D,$47,$83,$9E,$83,$21,$CD,$85,$3A,$75,$10,$47,$3E,$04,$4F ; $4BD0
    DB $11,$F7,$4D,$CD,$77,$4E,$21,$44,$4C,$3A,$27,$1C,$47,$11,$30,$98 ; $4BE0
    JP $4D04
    ASSERT $ == $4BF3
LIFE_READ_SWITCHES:
    ; A = complemented SW2:4. SW3:2 is high when off. Keep the rest of
    ; both banks independent, including SW3:1 demo music and C's difficulty.
    LD B,A
    LD A,($C100)
    RRCA
    RRCA ; Carry = raw SW3:2, set on the default Off position.
    LD A,B
    ADC A,A ; Mode = 2 * complemented SW2:4 + SW3:2. Off/Off selects 25K.
    LD ($9443),A
    RET
    DB $44 ; Unreachable after RET, retain 13AC sum of 4BC7..4CC6.
    ASSERT $ == $4C00
    DB $CD,$07,$02,$C0,$3E,$01,$32,$FF,$A7,$CD,$00,$14,$CD,$B8,$3A,$11 ; $4C00
    DB $04,$01,$FF,$1C,$FF,$21,$00,$01,$06,$00,$AF,$AE,$23,$10,$FC,$D6 ; $4C10
    DB $A9,$C2,$66,$00,$CD,$55,$07,$CD,$69,$07,$AF,$32,$2C,$94,$3C,$32 ; $4C20
    DB $2B,$94,$3A,$40,$94,$A7,$20,$06,$11,$07,$01,$C3,$38,$00,$11,$0D ; $4C30
    DB $01,$C3,$38,$00,$76,$F6,$48,$82,$7E,$F7,$48,$82,$86,$F8,$48,$82 ; $4C40
    DB $8E,$00,$00,$82,$CD,$31,$38,$CD,$FD,$54,$CD,$07,$02,$C0,$CD,$88 ; $4C50
    DB $5C ; $4C60
    LD DE,$010C ; INPUT YOUR INITIALS
    RST $38
    LD D,7
    RST $38
    XOR A ; Copyright record 0. Its row 29 replaces the blank record 1.
    CALL $3D29
    ; Read the terminator into dead D. Opcode 56 preserves both the
    ; 4BC7 and 4C09 native sums. 143E reloads DE before its first use.
    LD D,(HL)
    ASSERT $ == $4C6D
    DB $21,$50,$0D
    DB $7D,$44,$86,$23,$10,$FC,$FE,$90,$C2,$92,$01,$CD,$3E,$14,$21,$15 ; $4C70
    DB $94,$AF,$06,$05,$77,$23,$10,$FC,$36,$03,$ED,$5B,$13,$94,$3A,$19 ; $4C80
    DB $94,$21,$DC,$4D,$CF,$12,$CB,$92,$1A,$32,$10,$94,$C3,$0B,$08,$21 ; $4C90
    DB $CE,$85,$3A,$0A,$2F,$47,$4F,$11,$4F,$4E,$CD,$77,$4E,$21,$3C,$49 ; $4CA0
    DB $3A,$33,$41,$47,$11,$18,$98,$C3,$04,$4D,$21,$CE,$85,$3A,$56,$19 ; $4CB0
    DB $47,$3E,$04,$4F,$11,$BC,$4D,$C3,$77,$4E ; $4CC0
; 4B68 -> inline planet table4B70 -> Mars. Preserve native sum/arithmetic:
; C0+sum06E0..07DF must be00 or this renderer silently changes total lives.
; The build balances dead07DB, never this loop or its life-counter store.
    ASSERT $ == $4CCA
MARS_PLANET_LIFE_SUM:
    LD HL,$06E0
    LD B,0
    LD A,$C0
MARS_PLANET_SUM_LOOP:
    ADD A,(HL)
    INC HL
    DJNZ MARS_PLANET_SUM_LOOP
    LD B,A
    LD A,($9600)
    ADD A,B
    LD ($9600),A
    LD HL,$85EF
    LD A,2
    LD B,A
    LD C,A
    LD DE,$4E6F
    JP $4E77
    ASSERT $ == $4CEA
    DB $21,$AD,$85,$11,$9D,$43 ; $4CEA
    LD A,($070F) ; Native six-row constant. Retain4404's state-derived sum FE.
    DB $47,$3A,$54,$0F,$4F,$CD,$77,$4E,$11,$18,$98,$21,$69 ; $4CF3
    DB $4D,$3E,$12,$47,$3E,$01,$32,$FC,$A7,$3A,$07,$94,$A7,$20,$13 ; $4D00
    ; Upright planet copy. Each sprite record is four bytes.
    LD A,B
    ADD A,A
    ADD A,A
    LD C,A
    LD B,0
    LDIR
    RET
    ASSERT $ == $4D18
    DW $8777 ; Ship at x2, rows 23/24
    DB $EE,$F2,$9E
    DW $8778
    DB $F3,$F4,$9E
    ASSERT $ == $4D22
    DB $78,$0F,$E6,$7F,$47
    CALL $4F3F ; Native stage index=(960B-1) mod24, preserving original tables/text.
    DB $FE,$16,$0E,$88,$20,$02 ; $4D2A
    DB $0E,$A8,$E5,$FD,$E1,$D5,$DD,$E1,$FD,$7E,$00,$C6,$0F,$2F,$DD,$77 ; $4D30
    DB $00,$FD,$7E,$03,$C6,$0D,$2F,$DD,$77,$03,$DD,$71,$02,$DD,$71,$06 ; $4D40
    DB $FD,$7E,$01,$DD,$77,$05,$FD,$7E,$05,$DD,$77,$01,$EB,$3A,$E0,$1D ; $4D50
    DB $DF,$EB,$3A,$5C,$2E,$DF,$10,$CA,$C9,$68,$A8,$68,$69,$70,$A9,$68 ; $4D60
    DB $69,$78,$AE,$68,$69,$80,$AF,$68,$69,$88,$B4,$68,$69,$90,$B5,$68 ; $4D70
    DB $69,$68,$AA,$68,$79,$70,$AB,$68,$79,$78,$B0,$68,$79,$80,$B1,$68 ; $4D80
    DB $79,$88,$B6,$68,$79,$90,$B7,$68,$79,$68,$AC,$68,$89,$70,$AD,$68 ; $4D90
    DB $89,$78,$B2,$68,$89,$80,$B3,$68,$89,$88,$B8,$68,$89,$90,$B9,$68 ; $4DA0
    DB $89,$0A,$87,$0D,$3A,$EE,$6D,$37,$83,$83,$83,$9E,$83,$00,$E2,$01 ; $4DB0
    DB $D5,$00,$83,$00,$FD,$01,$3C,$07,$A3,$08,$EC,$09,$55,$00,$6B,$07 ; $4DC0
    DB $91,$08,$58,$03,$83,$00,$7D,$03,$CB,$03,$83,$00,$34,$E7,$03,$C4 ; $4DD0
    DB $FF,$25,$C2,$87,$88,$40,$51,$E8,$A5,$29,$B2,$6A,$C6,$BF,$C1,$FC ; $4DE0
    DB $C3,$F1,$B4,$0D,$B0,$0B,$F8,$83,$00,$83,$00,$32,$06,$A6,$0B,$83 ; $4DF0
    DB $00,$83,$00,$AD,$05,$EA,$0A,$99,$0B,$F0,$0B,$31,$0C,$28,$05,$83 ; $4E00
    DB $00,$CA,$06,$7C,$06,$9B,$06,$94,$06,$83,$00,$83,$00,$83,$00,$7A ; $4E10
    DB $06,$0A,$06,$83,$00,$83,$00 ; $4E20
    ASSERT $ == $4E27
    ; HUD command 5 needs the STAGE record and its end cursor for digits.
    ; The branch offset at $0DD4 used to be $1D. It now selects BONUS ($18).
    LD A,$1D
    NOP
    CALL $07E4
    LD A,($9609)
    DB $47,$04,$3A,$95,$12,$C6,$01,$27,$10,$FB,$21,$40,$00,$19,$EB,$0E ; $4E30
    DB $05
    JP $3EBC ; TRIPS_HUD also draws the native stage digits.
    DB $C9,$3A,$E0,$C0,$2F,$32,$31,$94,$C3,$19,$10,$83 ; $4E44
    DB $00,$BC,$00,$2E,$00,$83,$00,$75,$01,$F4,$01,$3B,$00,$14,$03,$BA ; $4E50
    DB $01,$A2,$00,$16,$0F,$D2,$03,$83,$00,$3E,$0F,$21,$03,$83,$00,$C7 ; $4E60
    DB $0D,$4B,$0E,$B3,$0E,$20,$0E,$78,$08,$1A,$13,$77,$1A,$13,$CB,$94 ; $4E70
    DB $77,$CB,$D4,$23,$10,$F3,$0D,$C8,$08,$47,$08,$3A,$16,$12,$90,$DF ; $4E80
    DB $18,$E7,$AF,$32,$FC,$A7,$21,$AD,$85,$11,$1A,$00,$0E,$06,$3E,$06 ; $4E90
    DB $47,$36,$83,$CB,$94,$36,$00,$CB,$D4,$2C,$10,$F5,$19,$0D,$20,$EE ; $4EA0
    DB $21,$10,$98,$3E,$0A,$47,$11,$08,$00,$36,$00,$19,$10,$FB,$C9 ; $4EB0
    LD HL,$9C40
    DB $C3,$DB,$4E ; $4EC2
    LD HL,$9C40
    DB $C3,$37,$4F ; $4EC8

 ; Native autonomous stage selector: every table stays at its original size.
    LD A,($960A)
    LD HL,$44A2
    RST $10
    EX DE,HL
    INCLUDE "../progression/autonomous-policy.asm"
    ASSERT $ == $4EF6
    DB $DD,$6E,$02,$FD,$66,$03,$19,$FD,$74,$03 ; $4EF6
    DB $DD,$75,$02,$DD,$6E,$03,$FD,$66,$00,$09,$FD,$74,$00,$DD,$75,$03 ; $4F00
    DB $C9 ; $4F10

; Challenge-only1.5x route/position ticks. No extra bullet updates/fire calls.
    LD HL,$9D40
    JR $4EDB

; New cycle0/1/2 is three regular waves,3 is chance. Preserve native speeds
; for each planet's first-wave formation across all three mirrored entries.
NOVA_ENTRY_VECTOR:
    LD A,($91AE)
    AND A
    JR NZ,$4F11
    INCLUDE "../progression/pair-count-policy.asm"
    LD HL,($9477) ; L = secondary selector, H = secondary active flag.
    LD A,H
    AND A
    LD A,L
    JR NZ,NOVA_LOOKUP_ENTRY_VECTOR
    BIT 2,(IX+10)
    JP NZ,$5F76 ; Return/settling states reuse+04: keep their native wave vector.
    LD A,(IX+4) ; Captured source vector, independent of the next queued choice.
NOVA_LOOKUP_ENTRY_VECTOR:
    LD HL,$37B9
    RST $10
    EX DE,HL
    JP CAP_DOUBLE_VECTOR ; Build-selected arithmetic, same two additions per axis.

    DEFS $4F37-$,$00
    ASSERT $ == $4F37
NOVA_DOUBLE_VECTOR_TICK:
    CALL $4EDB
    ; DE and BC retain the angular/radial increments. Apply them again at the
    ; native store tail: identical fixed-point result and final registers,
    ; without repeating the same vector lookup in a dense combat frame.
    JP $4EF6
    DEFS $4F3F-$,$00
    ASSERT $ == $4F3F
NOVA_NATIVE_STAGE:
    LD A,($960B)
    SUB 1
    RET NC
    LD A,23
    RET
    ASSERT $ == $4F48
NOVA_FORMATION_ANGLE:
    LD A,($960B)
    AND 3
    DEC A
    CP 2
    LD C,A ; FF/0/1/2 for normal/X-reflection/Y-reflection/chance.
    LD A,(HL)
    JR NC,NOVA_FORMATION_SIDE
    NEG ; Both reflections reverse angular direction.
    BIT 0,C
    JR NZ,NOVA_FORMATION_SIDE
    XOR $80 ; X-reflection:128-angle; Y-reflection:-angle.
NOVA_FORMATION_SIDE:
    LD B,A
    LD A,($9407)
    RRCA
    AND $80
    ADD A,B ; Preserve the native cocktail rotation.
    RET
    ASSERT $ == $4F65
NOVA_FORMATION_ROUTE:
    LD A,C
    CP 2
    LD A,(HL)
    RET NC
    XOR $80 ; Native route-bit7 maps heading to128-heading; radius is unchanged.
    RET
    DEFS $4F6F-$,$00
    ASSERT $ == $4F6F
    DB $00 ; $4F6F
    INCLUDE "../scoring/vector-expand.asm"
    DB $CD ; $4FAF
    DB $9A,$00,$32,$00,$C0,$21,$00,$00,$3A,$00,$00,$86,$23,$08,$7C,$FE ; $4FB0
    DB $60,$30,$06,$08,$32,$00,$C0,$18,$F2,$08,$D6,$00,$C2,$CC,$4F,$C3 ; $4FC0
    DB $6E,$06 ; $4FD0
    INCLUDE "../scoring/vector-quarters.asm"
    INCLUDE "../scoring/survival-controller.asm"
; Retired row0: regular Neptune uses row23, secondary begins at515A.
    XOR A
    LD ($961F),A
    JP $5C5B ; Queue 00 to silence music and effects before the 15 travel cue.
    NOP
    DB $12,$52,$12,$52,$6D,$16,$6D,$16 ; $515A | Retained secondary-table alias.
    DB $31,$52 ; $5162
    DB $23,$30 ; $5164
    DB $31,$52 ; $5166
    DB $23,$30 ; $5168 | source-proven chance alias27->25,160 units and reversal.
    DB $6F,$52 ; $516A
    DB $8B,$52 ; $516C
    DB $6F,$52 ; $516E
    DB $8B,$52 ; $5170
    INCLUDE "../scoring/orb-spread.asm"
    DB $CC,$52 ; $5182
    DB $46,$44 ; $5184
    DB $CC,$52 ; $5186
    DB $46,$44 ; $5188
    DB $29,$53 ; $518A
    DB $45,$53 ; $518C
    DB $61,$53 ; $518E
    DB $7D,$53 ; $5190
    INCLUDE "../scoring/orb-select.asm"
    DB $D2,$20 ; $51A2
    DB $D9,$54 ; $51A4
    DB $D2,$20 ; $51A6
    DB $D9,$54 ; $51A8
    DB $66,$54 ; $51AA
    DB $54,$21 ; $51AC
    DB $82,$54 ; $51AE
    DB $54,$21 ; $51B0
    INCLUDE "../scoring/survival-restore.asm"
    DB $BA,$54 ; $51C2
    DB $09,$54 ; $51C4
    DB $BA,$54 ; $51C6
    DB $09,$54 ; $51C8
    DB $36,$55 ; $51CA
    DB $36,$55 ; $51CC
    DB $6E,$55 ; $51CE
    DB $6E,$55 ; $51D0
    INCLUDE "../scoring/formation-row.asm"
    DB $A6,$55 ; $51E2
    DB $C5,$55 ; $51E4
    DB $A6,$55 ; $51E6
    DB $C5,$55 ; $51E8
    DB $22,$56 ; $51EA
    DB $3E,$56 ; $51EC
    DB $22,$56 ; $51EE
    DB $76,$56 ; $51F0
    INCLUDE "../scoring/vector-outer.asm"
    DB $92,$56 ; $5202
    DB $B1,$56 ; $5204
    DB $92,$56 ; $5206
    DB $B1,$56 ; $5208
    DB $12,$52 ; $520A
    DB $12,$52 ; $520C
    DB $6D,$16 ; $520E
    DB $6D,$16 ; $5210
    DB $0A,$D0,$00,$01,$D0,$00,$0F,$D0,$00,$1D,$D0,$00,$2B,$D0 ; $5212
    DB $00,$39,$B0,$80,$08,$B0,$80,$16,$B0,$80,$24,$B0,$80,$32,$B0,$80 ; $5220
    DB $40,$0A,$70,$08,$01,$70,$08,$0D,$70,$08,$19,$70,$08,$25,$70,$08 ; $5230
    DB $31,$10,$88,$01,$10,$88,$0D,$10,$88,$19,$10,$88,$25,$10,$88,$31 ; $5240
    INCLUDE "../warnings/project.asm"
    DB $09 ; $526F
    DB $80,$15,$01,$82,$14,$08,$84,$15,$0F,$86,$14,$16,$88,$14,$1D,$7E ; $5270
    DB $14,$08,$7C,$15,$0F,$7A,$14,$16,$78,$14,$1D,$09,$00,$95,$01,$02 ; $5280
    DB $94,$08,$04,$95,$0F,$06,$94,$16,$08,$94,$1D,$FE,$94,$08,$FC,$95 ; $5290
    DB $0F,$FA,$94,$16,$F8,$94,$1D ; $52A0
    INCLUDE "../warnings/project-x.asm"
    DB $CD,$28,$14,$32,$00,$C0,$C3,$BE,$20,$0A,$B0,$01,$01 ; $52C3
    DB $B0,$01,$0B,$B0,$01,$15,$B0,$01,$1F,$B0,$01,$29,$10,$81,$01,$10 ; $52D0
    DB $81,$0B,$10,$81,$15,$10,$81,$1F,$10,$81,$29 ; $52E0
    INCLUDE "../warnings/forecast.asm"
    DB $09,$B0,$0A,$01,$B0,$0A,$0A ; $5329
    DB $B0,$0B,$13,$B0,$0A,$1C,$B0,$0A,$25,$B0,$0B,$2E,$B0,$0A,$37,$B0 ; $5330
    DB $0A,$40,$B0,$0B,$49,$09,$D0,$0C,$01,$D0,$0C,$0A,$D0,$0D,$13,$D0 ; $5340
    DB $0C,$1C,$D0,$0C,$25,$D0,$0D,$2E,$D0,$0C,$37,$D0,$0C,$40,$D0,$0D ; $5350
    DB $49,$09,$30,$8A,$01,$30,$8A,$0A,$30,$8B,$13,$30,$8A,$1C,$30,$8A ; $5360
    DB $25,$30,$8A,$2E,$30,$8B,$37,$30,$8A,$40,$30,$8B,$49,$09,$50,$8C ; $5370
    DB $01,$50,$8C,$0A,$50,$8D,$13,$50,$8C,$1C,$50,$8C,$25,$50,$8C,$2E ; $5380
    DB $50,$8D,$37,$50,$8C,$40,$50,$8D,$49 ; $5390
; Proven equivalent launch storage: native secondary transform and foreground forecast.
    INCLUDE "../warnings/foreground.asm"
ENTRY_WARNING_SAVE_CELL:
    LD (IX+0),L
    LD (IX+1),H
    LD (IX+4),A
    LD A,(HL)
    LD (IX+2),A
    RES 2,H
    LD A,(HL)
    LD (IX+3),A
    SET 2,H ; Restore the $8400..$87FF tile address for the paired arrow.
    LD DE,5
    ADD IX,DE
    RET
    DEFS $53F5-$,$00
ENTRY_SECONDARY_ACTOR:
    CALL $0454
    LD C,$80 ; Tag only the secondary caller, preserving its native angle/spacing.
    JP $3584
    DEFS $53FD-$,$00
ENTRY_SECONDARY_STORAGE_WAVE:
    LD ($9B05),A
    LD HL,$4F6F
    CALL $4F48
    JP $0428
    ASSERT $ <= $5409
    DEFS $5409-$,$00
    DB $0A,$60,$13,$01,$60,$13,$0C ; $5409
    DB $60,$13,$17,$60,$13,$22,$60,$13,$2D,$20,$93,$01,$20,$93,$0C,$20 ; $5410
    DB $93,$17,$20,$93,$22,$20,$93,$2D ; $5420
    INCLUDE "../warnings/component.asm"
    DB $09,$D0,$04,$01,$D0,$04,$09,$D0,$04,$11 ; $5466
    DB $D0,$05,$19,$D0,$04,$21,$D0,$04,$29,$D0,$05,$31,$D0,$05,$39,$D0 ; $5470
    DB $05,$41,$09,$70,$84,$01,$70,$84,$09,$70,$84,$11,$70,$84,$19,$70 ; $5480
    DB $85,$21,$70,$84,$29,$70,$85,$31,$70,$85,$39,$70,$85,$41 ; $5490
    INCLUDE "../warnings/dispatch.asm"
    DB $0A,$70,$18,$01,$70,$18 ; $54BA
    DB $0F,$70,$18,$1D,$70,$18,$2B,$70,$18,$39,$10,$98,$01,$10,$98,$0F ; $54C0
    DB $10,$98,$1D,$10,$98,$2B,$10,$98,$39,$0A,$60,$19,$01,$60,$19,$0C ; $54D0
    DB $60,$19,$17,$60,$19,$22,$60,$19,$2D,$20,$99,$01,$20,$99,$0C,$20 ; $54E0
    DB $99,$17,$20,$99,$22,$20,$99,$2D ; $54F0
    INCLUDE "../warnings/arrows.asm"
    DB $09,$90,$1A,$01,$90,$1B,$0B,$90,$1A,$15 ; $5536
    DB $90,$1C,$1F,$90,$1A,$29,$90,$1D,$33,$90,$1A,$3D,$90,$1E,$47,$90 ; $5540
    DB $1A,$51 ; $5550
    INCLUDE "../warnings/spare.asm"
    DB $09,$B0 ; $556E
    DB $1F,$01,$B0,$20,$0B,$B0,$1F,$15,$B0,$21,$1F,$B0,$1F,$29,$B0,$22 ; $5570
    DB $33,$B0,$1F,$3D,$B0,$23,$47,$B0,$1F,$51 ; $5580
    INCLUDE "../warnings/project-tile.asm"
    DB $0A,$30,$24,$01,$30,$24,$13,$30,$24,$25 ; $55A6
    DB $30,$24,$37,$30,$24,$49,$D0,$A4,$01,$D0,$A4,$13,$D0,$A4,$25,$D0 ; $55B0
    DB $A4,$37,$D0,$A4,$49,$0A,$F0,$25,$01,$F0,$25,$13,$F0,$25,$25,$F0 ; $55C0
    DB $25,$37,$F0,$25,$49,$90,$A5,$01,$90,$A5,$13,$90,$A5,$25,$90,$A5 ; $55D0
    DB $37,$90,$A5,$49 ; $55E0
    INCLUDE "../warnings/foreground-second.asm"
    DB $09,$80,$26,$01,$80,$27,$0B,$80,$28,$15,$80,$26,$1F,$80 ; $5622
    DB $26,$29,$00,$A6,$01,$00,$A7,$0B,$00,$A8,$15,$00,$A6,$1F,$09,$90 ; $5630
    DB $29,$01,$90,$2A,$0B,$90,$2B,$15,$90,$29,$1F,$90,$29,$29,$F0,$A9 ; $5640
    DB $01,$F0,$AA,$0B,$F0,$AB,$15,$F0,$A9,$1F ; $5650
    INCLUDE "../warnings/wait-gate.asm"
    DB $09,$F0,$29,$01,$F0,$2A,$0B,$F0,$2B,$15 ; $5676
    DB $F0,$29,$1F,$F0,$29,$29,$90,$A9,$01,$90,$AA,$0B,$90,$AB,$15,$90 ; $5680
    DB $A9,$1F,$0A,$60,$2C,$01,$60,$2C,$0F,$60,$2C,$1D,$60,$2C,$2B,$60 ; $5690
    DB $2C,$39,$20,$AC,$01,$20,$AC,$0F,$20,$AC,$1D,$20,$AC,$2B,$20,$AC ; $56A0
    DB $39,$0A,$A0,$2D,$01,$A0,$2D,$0F,$A0,$2D,$1D,$A0,$2D,$2B,$A0,$2D ; $56B0
    DB $39,$60,$AD,$01,$60,$AD,$0F,$60,$AD,$1D,$60,$AD,$2B,$60,$AD,$39 ; $56C0
    INCLUDE "../warnings/radius.asm"
    INCLUDE "../warnings/project-row.asm"
; Native source-built quarter sine and packed48-entry storage/warning flags.
    INCLUDE "../warnings/sine.asm"
    INCLUDE "../warnings/flags.asm"
    ASSERT $ == $577E

    INCLUDE "../progression/route-index.asm"
    DB $21,$00 ; $57DC
    DB $90,$11,$01,$90,$01,$FF,$07,$36,$00,$ED,$B0 ; $57DE
    CALL $0471 ; Cold initialization of the warning ownership count, preserving watchdog service.
    DB $C3,$10 ; $57EC
    DB $30 ; $57EE
    INCLUDE "../progression/route-first.asm"
    DB $21,$00,$84,$01,$00,$04,$16,$83,$72,$23 ; $5854
    DB $0B,$79,$B0,$20,$F9,$21,$00,$95,$06,$40,$36,$FF,$23,$10,$FB,$C3 ; $585E
    DB $80,$09 ; $586E
    INCLUDE "../progression/route-last.asm"
    DB $3A,$00,$90,$3C,$C0,$3A,$00,$94,$E6,$01,$CA,$D7,$59,$CD,$21,$59 ; $590E
    DB $CD,$43,$59,$3A,$01,$90,$67,$2E,$28,$16,$04,$1E,$09,$01,$04,$00 ; $591E
    DB $D9,$11,$10,$00,$06,$0A,$21,$30,$93,$FD,$21,$50,$9E,$CD,$79,$5B ; $592E
    DB $C8,$32,$00,$90,$C9,$C3,$81,$9A,$A7,$C0 ; $593E
    ASSERT $ == $5948
    LD A,($9001)
    SUB 5
    LD C,A ; Kept for the private suffix after a native miss.
    LD HL,$9810
    LD B,10
    LD A,($915E)
    AND A
    JR Z,$595A
    DEC B ; Retain the nine-slot prefix while 915E is set.
    ASSERT $ == $595A
    LD DE,$240D ; Native radial origin and common width.
BODY_NEXT:
    LD A,(HL)
    SUB D
    CP E
    JR C,BODY_NEAR
BODY_ADVANCE:
    LD A,L
    ADD A,8
    LD L,A
    DJNZ BODY_NEXT
    RET
BODY_NEAR:
    INC L
    INC L
    INC L
    LD A,(HL)
    SUB C
    CP E
    DEC L ; DEC preserves carry.
    DEC L
    DEC L
    JR NC,BODY_ADVANCE
    ; Resolve the matching radius to a 16-byte record. Empty views
    ; and incoming objects cannot kill the ship.
    PUSH HL
    LD A,L
    ADD A,A
    JR C,BODY_ACTIVE ; Only the private views at 9E80/88 carry.
    SUB $10
    LD H,$90
BODY_ACTIVE:
    LD L,A
    ; Odd frames usually check only contact. A projectile already in
    ; contact gets first chance. A surviving enemy still hits the ship.
    CALL $0258
    LD A,(HL)
    INC A
    JR NZ,BODY_STALE
    PUSH HL
    POP IX
    LD A,(IX+10)
    DEC A
    JR Z,BODY_STALE
    LD A,$F0
    LD (HL),A
    LD ($9000),A
    POP HL
    LD DE,$0402
    RST $38
    RET
BODY_STALE:
    POP HL
    JR BODY_ADVANCE
    ASSERT $ <= $599D
    DEFS $599D-$,0
    DB $3A ; $599D
    DB $00,$C0,$2F,$4F,$E6,$03,$C6,$03,$FE,$06,$20,$02,$3E,$FF,$32,$41 ; $599E
    DB $94,$79,$0F,$0F,$4F,$E6,$01,$32,$42,$94,$79,$0F,$4F,$E6,$01 ; $59AE
    ASSERT $ == $59BD
    CALL LIFE_READ_SWITCHES
    DB $79,$0F,$4F,$E6,$07,$32,$44,$94,$79,$0F,$0F,$0F,$E6,$01 ; $59C0
    DB $32,$46,$94,$32,$00,$C0,$C3,$01,$19,$21,$E7,$59,$E5,$3A,$00,$93 ; $59CE
    DB $3C,$CA,$04,$5A,$3C,$CA,$77,$5A,$E1,$21,$F7,$59,$E5,$3A,$10,$93 ; $59DE
    DB $3C,$CA,$2A,$5A,$3C,$CA,$9C,$5A,$E1,$3A,$20,$93,$3C,$CA,$50,$5A ; $59EE
    DB $3C,$C0,$C3,$C1,$5A,$C9 ; $59FE
; Keep the six native dispatch addresses. Share each shape's collision
; checks to fit the main-CPU sound hooks between the volley handlers.
    ASSERT $ == $5A04
    LD HL,$9900
    CALL SINGLE_VOLLEY
    RET Z
    LD ($9300),A
    XOR A
    LD ($9900),A
    RET
SINGLE_VOLLEY:
    LD A,(HL)
    INC L
    INC L
    INC L
    LD H,(HL)
    LD DE,$0307
    CALL $5AE6
    RET NZ
    LD DE,$050B
    CALL $5B53
    JR ROUTED_VOLLEY_RESULT
    DEFS $5A2A-$,0
    ASSERT $ == $5A2A
    LD HL,$9908
    CALL SINGLE_VOLLEY
    RET Z
    LD ($9310),A
    XOR A
    LD ($9908),A
    RET
PAIRED_VOLLEY:
    LD A,(HL)
    INC L
    INC L
    INC L
    LD H,(HL)
    LD DE,$0510
    CALL $5AE6
    RET NZ
    CALL $5B66
    JR ROUTED_VOLLEY_RESULT
    ASSERT $ == $5A4A
    LD ($919E),A ; Native death store from $0917.
    JP $2AA7 ; Reset the regular bonus only.
    ASSERT $ == $5A50
    LD HL,$9910
    CALL SINGLE_VOLLEY
    RET Z
    LD ($9320),A
    XOR A
    LD ($9910),A
    RET
; One countdown per sound latch, immediately after both players' armor.
; Start it at delivery, so earlier queued sounds cannot shorten the ping.
; On expiry use this frame's latch slot and leave the FIFO intact.
ARMOR_SOUND_TICK:
    LD A,($97C8)
    OR A
    JR Z,ARMOR_SOUND_DRAIN
    DEC A
    LD ($97C8),A
    JR NZ,ARMOR_SOUND_DRAIN
    LD A,$93
    JP $5C38
ARMOR_SOUND_DRAIN:
    LD A,(HL)
    AND A
    RET Z
    JP $5C25
    DEFS $5A77-$,0
    ASSERT $ == $5A77
    LD HL,$9900
    CALL PAIRED_VOLLEY
    RET Z
    LD ($9300),A
    XOR A
    LD ($9900),A
    LD ($9904),A
    RET
ROUTED_VOLLEY_RESULT:
    RET Z                  ; Miss.
    LD DE,$0402            ; Flying: 100 for each armor layer or the kill.
    RST $38
    LD A,$F0               ; Consume the volley even when the queue index wraps.
    AND A
    RET
    DEFS $5A93-$,0
; The two bonus rules share a single player-local stage reader.
; A negative streak byte means the stage byte has wrapped at least once.
    ASSERT $ == $5A93
    LD A,($961E)
    OR A
    RET M ; $80..$88 exceeds both caps.
    LD A,($9609)
    RET
    ASSERT $ == $5A9C
    LD HL,$9908
    CALL PAIRED_VOLLEY
    RET Z
    LD ($9310),A
    XOR A
    LD ($9908),A
    LD ($990C),A
    RET
; The native gameplay/demo gate preserves AF, including the armor carry.
; These private FIFO tags never reach the sound board.
PARKED_ARMOR_SOUND:
    CALL $310E
    RET NC
    LD A,$72
    JR QUEUE_ARMOR_SOUND
DIVING_ARMOR_SOUND:
    CALL $3E69
    LD A,$79
QUEUE_ARMOR_SOUND:
    CALL $5C4A
    LD A,$F0
    RET
    DEFS $5AC1-$,0
    ASSERT $ == $5AC1
    LD HL,$9910
    CALL PAIRED_VOLLEY
    RET Z
    LD ($9320),A
    XOR A
    LD ($9910),A
    LD ($9914),A
    RET
; Native effect $13 has a soft attack before the louder chime. Stop
; after two frames in the ring or nine while diving. A fresh hit rearms.
ARMOR_SOUND_OUTPUT:
    CP $72
    JR Z,ARMOR_SOUND_START
    CP $79
    JP NZ,$5C38
ARMOR_SOUND_START:
    AND $0F
    LD ($97C8),A
    LD A,$13
    JP $5C38
    DEFS $5AE6-$,0
    INCLUDE "../scoring/parked-collision.asm"
; Both volley types enter with H=shot bearing, L=radius, DE=angular
; bounds. Fold the lower bound into D once. Start at the first angle.
    LD A,H
    SUB D
    LD D,A
    LD C,L
    LD HL,$9813
    LD B,10
    JP CAP_HIT_SINGLE
    DEFS $5B63-$,0
ROUTED_SHOT_STALE:
    POP HL
    JR ROUTED_SHOT_RESTORE
    ASSERT $ == $5B66
    JR $5B53
; Only a geometric match needs an activity record. Native records
; start at 9010, private at 9E00. HL points to the candidate radius.
ROUTED_SHOT_MATCH:
    PUSH HL
    LD A,L
    ADD A,A
    LD L,A
    BIT 1,H
    JR NZ,ROUTED_SHOT_ACTIVE
    SUB $10
    LD L,A
    LD H,$90
    JR ROUTED_SHOT_ACTIVE
    DEFS $5B79-$,0
    ASSERT $ == $5B79
    DB $7E,$3C,$C2,$95,$5B
    DB $D9,$FD,$7E,$03,$94,$82,$BB,$30,$0F,$FD,$7E,$00,$95,$82,$BB,$30 ; $5B7E
    DB $07,$D9,$3E,$F0,$77,$A7,$C9,$D9,$FD,$09,$D9,$19,$10,$DD,$AF,$C9 ; $5B8E
    DB $7E,$3C,$C2,$B9,$5B,$D9,$FD,$7E,$03,$94,$82,$BB,$30,$0E,$D9 ; $5B9E
    ASSERT $ == $5BAD
    CALL PARKED_ARMOR_SOUND
    EXX
    LD DE,$0401            ; Parked: 50 for each armor layer or the kill.
    RST $38
    LD A,$F0               ; Same consumed-volley result as a flying hit.
    AND A
    RET
    DB $D9,$FD,$09,$D9,$19 ; $5BB9
    DB $10,$DE,$D9,$AF,$C9 ; $5BBE
    ASSERT $ == $5BC3
; View-first scan. Stay on the same page for both view pools.
; Empty views may be stale, so a match still requires activity FF.
ROUTED_SHOT_NEXT:
    LD A,(HL)
    SUB D
    CP E
    JR NC,ROUTED_SHOT_SKIP
    DEC L
    DEC L
    DEC L
    LD A,(HL)
    SUB C
    ADD A,15
    CP 21
    JR C,ROUTED_SHOT_MATCH
ROUTED_SHOT_RESTORE:
    INC L
    INC L
    INC L
ROUTED_SHOT_SKIP:
    LD A,L
    ADD A,8
    LD L,A
    DJNZ ROUTED_SHOT_NEXT
    XOR A
    RET
ROUTED_SHOT_ACTIVE:
    LD A,(HL)
    INC A
    JR NZ,ROUTED_SHOT_STALE
    CALL $3DC1 ; ARMOR_HIT, preserve carry through the pool return.
    POP HL
    RET NC
    JP DIVING_ARMOR_SOUND
    ASSERT $ <= $5BEA
    DEFS $5BEA-$,0
    ASSERT $ == $5BEA
    DB $7E,$3C,$C2,$16,$5C,$D9,$FD,$7E,$03,$94,$82,$BB,$38,$10,$FD,$7E,$03,$94,$C6,$60 ; $5BEA
    DB $FE,$C1,$38,$15,$D9,$36,$F0,$C3,$16,$5C,$FD,$7E,$00,$95,$82,$BB ; $5BFE
    DB $30,$07,$D9,$3E,$F0,$77,$A7,$C9,$D9,$FD,$09,$D9,$19,$10,$CD,$AF ; $5C0E
    DB $C9 ; $5C1E
    JP $1136 ; Publish chance previews only on their forecast frame phase.
    ASSERT $ == $5C22
    JP ARMOR_SOUND_TICK
    DEC (HL)
    PUSH AF
    INC HL
    LD A,(HL)
    CALL ARMOR_SOUND_OUTPUT
    POP AF
    RET Z
    ASSERT $ == $5C2E
    DB $3D,$06,$00,$4F,$5D,$54,$23,$ED,$B0,$C9,$32,$00,$C1,$32,$80,$C0 ; $5C2E
    DB $C9,$E5,$F5,$3A,$69,$96,$A7,$20,$16,$F1,$E1,$C9,$E5,$F5,$3A,$69 ; $5C3E
    DB $96,$A7,$20,$0B,$3A,$46,$94,$A7,$20,$05,$F1,$E1,$C9,$E5,$F5,$21 ; $5C4E
    DB $43,$95,$34,$7E,$CF,$F1,$77,$E1,$C9,$3A,$2C,$94,$D6,$08,$FE,$03 ; $5C5E
    DB $D0,$C3,$78,$5C,$3A,$69,$96,$A7,$20,$EF,$AF,$CD,$5B,$5C,$3A,$8B ; $5C6E
    DB $09,$C3,$5B,$5C ; $5C7E

; Preserve original sound command35 despite moving DEC(HL) at0C27.
    LD A,($09C8)
    JP $5C4A

    DB $3A,$1C,$12,$C3,$5B,$5C ; $5C88
    DB $3A,$F5,$0D,$C3,$4A,$5C,$3A,$51,$0F,$C3,$4A,$5C ; $5C8E
    ASSERT $ == $5C9A
    LD A,$05 ; All later warps keep the fast sweep.
    ASSERT $ == $5C9C
    PUSH AF
    LD A,$FF
    CALL $5C5B ; Clear effects before either sweep.
    POP AF
    JP $5C3F ; Retain the original gameplay-only gate.
    ASSERT $ == $5CA6
    DB $3A,$79,$00,$C3,$4A,$5C,$3A,$36 ; $5C9E
    DB $01,$C3,$4A,$5C,$FD,$7E,$00,$FE,$60,$38,$21,$FE,$B0,$38,$0B,$3A ; $5CAE
    DB $0E,$91,$B7,$C0,$3A,$58,$12,$C3,$4A,$5C,$3A,$0E,$91,$FE,$17,$D0 ; $5CBE
    DB $3A,$10,$08,$32,$0E,$91,$3A,$B5,$37,$C3,$4A,$5C,$3A,$00,$38,$32 ; $5CCE
    DB $0E,$91,$3A,$DD,$01,$C3,$4A,$5C,$3A,$00,$94,$E6,$01,$C8,$3A,$93 ; $5CDE
    DB $9E,$21,$01,$90,$96,$C6,$18,$FE,$31,$D0,$3A,$8A,$09,$C3,$4A,$5C ; $5CEE
    DB $3A,$FC,$06,$C3,$4A,$5C,$3A,$2E,$93,$21,$01,$90,$96,$C6,$38,$FE ; $5CFE
    DB $71,$D0 ; $5D0E
    ; Keep the sound IDs formerly borrowed from $0DE1 and $0DD6.
    ; Both bytes moved when the stage rollover handler was added.
    ASSERT $ == $5D10
    LD A,$0A
    NOP
    JP $5C4A
    DB $3A,$63,$10,$C3,$5B,$5C,$3A,$EC ; $5D16
    DB $40,$C3,$4A,$5C,$FD,$7E,$00,$FE,$60,$38,$10,$FE,$B0,$38,$06 ; $5D1E
    ASSERT $ == $5D2D
    LD A,$1E
    NOP
    JP $5C4A
    DB $3A,$B7,$00,$C3,$4A,$5C,$3A,$A0,$00,$C3,$4A ; $5D33
    DB $5C,$3A,$F7,$00,$C3,$4A,$5C,$FD,$7E,$00,$FE,$60,$38,$10,$FE,$B0 ; $5D3E
    DB $38,$06,$3A,$24,$2E,$C3,$4A,$5C,$3A,$AC,$32,$C3,$4A,$5C,$3A,$7D ; $5D4E
    DB $1B,$C3,$4A,$5C,$3A,$A2,$09,$C3,$4A,$5C,$3A,$AA,$09,$C3,$4A,$5C ; $5D5E
    DB $3A,$1C,$12,$CD,$5B,$5C,$3A,$F9,$09,$CD,$5B,$5C,$3A,$84,$40,$CD ; $5D6E
    DB $4A,$5C,$3A,$0E,$39,$C3,$4A,$5C,$3A,$95,$4C,$C3,$4A,$5C,$3A,$8C ; $5D7E
    DB $4C,$C3,$3F,$5C,$3A,$12,$35,$CD,$3F,$5C,$3A,$66,$13,$C3,$5B,$5C ; $5D8E
    DB $3A,$BB,$11,$C3,$3F,$5C,$3A,$32,$0A,$C3,$3F,$5C,$3A,$11,$14,$C3 ; $5D9E
    DB $3F,$5C,$3A,$C5,$00,$C3,$3F,$5C,$3A,$55,$22,$C3,$5B,$5C,$3A,$FC ; $5DAE
    DB $24,$C3,$5B,$5C,$3A,$03,$12,$C3,$5B,$5C,$3A,$FF,$08,$C3,$5B,$5C ; $5DBE
    DB $3A,$4F,$15,$C3,$5B,$5C ; $5DCE
    ASSERT $ == $5DD4
    ; Silence the nine music channels before the hyperspace effects.
    ; The old command came from inside the mutable parked-ring loop.
    LD A,($09F9) ; Same protected 24 as the native stop at 5D74.
    JP $5C5B

; 19A1 folds quadrants and indexes this component table. Live motion data, not unused padding.
PLAYER_ANGLE_COMPONENTS:
    DB $00,$02,$05,$07,$0A,$0C,$0F,$11,$14,$16,$19,$1B,$1E,$20,$22,$25 ; $5DDA
    DB $27,$2A,$2C,$2E,$30,$33,$35,$37,$39,$3B,$3D,$3F,$41,$43,$45,$47 ; $5DEA
    DB $49,$4B,$4C,$4E,$50,$51,$53,$54,$56,$57,$59,$5A,$5B,$5C,$5D,$5F ; $5DFA
    DB $5F,$60,$61,$62,$63,$64,$64,$65,$65,$66,$66,$67,$67,$67,$67,$67 ; $5E0A
    DB $CD,$88,$5C,$CD,$D4,$5D,$3A,$40,$94,$A7,$C2,$0B,$08,$CD,$5A,$13 ; $5E1A
    DB $C3,$0B,$08 ; $5E2A

; 1A15 indexes this offset data to place the four hardware pieces of the player actor.
PLAYER_PIECE_OFFSETS:
    DB $FC,$F6,$FF,$FC,$FB,$F7,$00,$FC,$FC,$F8,$FB,$00,$FB,$FA,$FD,$01 ; $5E2D
    DB $00,$FB,$FB,$FD,$FD,$FC,$FA,$01,$FD,$FD,$F8,$00,$FD,$FC,$F7,$FF ; $5E3D
    DB $FB,$FC,$F5,$FF,$F4,$FC,$FA,$FF,$F4,$FD,$F9,$00,$F4,$FC,$F7,$01 ; $5E4D
    DB $F1,$FB,$F6,$FD,$F6,$FA,$F4,$01,$F5,$F8,$F6,$00,$F6,$F7,$F1,$FC ; $5E5D
    DB $F5,$F6,$F2,$FC,$F1,$F5,$F6,$FA,$F6,$F1,$F5,$F9,$F4,$F0,$F6,$F7 ; $5E6D
    DB $F6,$F4,$F1,$F6,$F7,$F0,$F4,$F5,$F9,$F1,$F4,$F4,$FA,$F2,$F4,$F5 ; $5E7D
    DB $F5,$F2,$FB,$F5,$F7,$F2,$FD,$F5,$F8,$F1,$FD,$F4,$FA,$F0,$FD,$F5 ; $5E8D
    DB $FB,$F4,$00,$F6,$FD,$F0,$FB,$F7,$FB,$F1,$FC,$F9,$00,$F5,$FB,$FA ; $5E9D

; 32 five-byte entries selected by angle; attributes plus four code bytes.191F consumes the record to draw four pieces.
PLAYER_ORIENTATION_GRAPHICS:
    DB $40,$22,$23,$24,$25,$40,$1E,$1F,$20,$21,$40,$1C,$1D,$1A,$1B,$40 ; $5EAD
    DB $16,$17,$18,$19,$40,$14,$15,$12,$13,$40,$10,$11,$0E,$0F,$40,$0C ; $5EBD
    DB $0D,$0A,$0B,$40,$08,$09,$06,$07,$40,$04,$05,$02,$03,$C0,$08,$09 ; $5ECD
    DB $06,$07,$C0,$0C,$0D,$0A,$0B,$C0,$10,$11,$0E,$0F,$C0,$14,$15,$12 ; $5EDD
    DB $13,$C0,$16,$17,$18,$19,$C0,$1C,$1D,$1A,$1B,$C0,$1E,$1F,$20,$21 ; $5EED
    DB $C0,$22,$23,$24,$25,$80,$21,$20,$1F,$1E,$80,$1B,$1A,$1D,$1C,$80 ; $5EFD
    DB $19,$18,$17,$16,$80,$13,$12,$15,$14,$80,$0F,$0E,$11,$10,$80,$0B ; $5F0D
    DB $0A,$0D,$0C,$80,$07,$06,$09,$08,$00,$03,$02,$05,$04,$00,$07,$06 ; $5F1D
    DB $09,$08,$00,$0B,$0A,$0D,$0C,$00,$0F,$0E,$11,$10,$00,$13,$12,$15 ; $5F2D
    DB $14,$00,$19,$18,$17,$16,$00,$1B,$1A,$1D,$1C,$00,$21,$20,$1F,$1E ; $5F3D
    ASSERT $ == $5F4D
    CALL $3804
    CALL $0D0B ; OPENING_WARP, once per new credit.
    LD HL,$9010
    LD DE,$9011
    XOR A
    LD (HL),A
    LD BC,$039F
    CALL $20F3 ; 15 initial LDI then 57 blocks of 16. Clear 9010..93AF.
    CALL RESET_PLAYERS
    JR $5F73
RESET_PLAYERS:
    ASSERT $ == $5F66
    ; Only fresh start and final game exit enter with A=B=0. Clear
    ; active and both saved turn blocks, leaving 9660/61 and credits alone.
    LD DE,$9601
    LD H,D
    LD L,B
    LD (HL),A
    LD C,$5F
    LDIR
    JP $2115 ; Reset player selector at both boundaries.
    ASSERT $ == $5F73
    JP TUNE_NEW_GAME ; Clear scores then skip the owned helper bytes.
    ASSERT $ == $5F76
ENTRY_NATIVE_VECTOR:
    LD A,($960B)
    CALL $14D6
    JP NOVA_LOOKUP_ENTRY_VECTOR
    DEFS $5F7F-$,0
    DB $22,$27,$96,$22,$47,$96,$3A,$41,$94,$32,$20,$96,$47,$3A ; $5F7F
    DB $58,$94,$A7,$28,$04,$78,$32,$40,$96,$11,$00,$04,$FF,$3C,$32,$2C ; $5F8D
    DB $96,$32,$4C,$96,$3E,$24,$32,$21,$96,$32,$41,$96,$32,$25,$96,$32 ; $5F9D
; 5FAF unused LD A,(nn), followed immediately by LD A,5A. Read an immutable
; low-ROM byte with the same13T instruction; address bytes balance full-ROM sum00.
; A and flags have no live use here. Never disable the native integrity checks.
    DB $45,$96,$3A,$0A,$00,$3E,$5A,$32,$65,$94,$CD,$43,$0E,$CD,$F2,$3A ; $5FAD
    DB $C3,$0B,$08,$30,$31,$32,$33,$2E,$2F,$2C,$2D,$2A,$2B,$28,$29,$26 ; $5FBD
    DB $27,$24,$25,$22,$23,$20,$21,$26,$27,$24,$25,$2A,$2B,$28,$29,$2E ; $5FCD
    DB $2F,$2C,$2D,$30,$31,$32,$33,$2D,$2C,$2F,$2E,$29,$28,$2B,$2A,$25 ; $5FDD
    DB $24,$27,$26,$21,$20,$23,$22,$25,$24,$27,$26,$29,$28,$2B,$2A,$2D ; $5FED
    DB $2C,$2F,$2E ; $5FFD
    ASSERT $ == $6000
