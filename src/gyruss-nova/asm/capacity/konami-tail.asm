; Generated physical converter; same native geometry.
    DB $9F,$FB,$70 ; $FA00 JSR bounded score-popup projection; ordinary geometry unchanged
    DB $64,$C4 ; $FA03 LDB ,U
    DB $05,$7C ; $FA05 BEQ 0xf35f
    DB $CD ; $FA07 CLRA
    DB $8E,$8B ; $FA08 LDA D,X
    DB $1F,$08 ; $FA0A STA <0x8
    DB $A6,$E4,$00 ; $FA0C LDX #0xe400
    DB $6E,$43 ; $FA0F LDB 0x3,U
    DB $6D ; $FA11 CLRA
    DB $DA ; $FA12 LSLB
    DB $CB ; $FA13 ROLA
    DB $12,$8B ; $FA14 LEAX D,X
    DB $6E,$89,$02,$00 ; $FA16 LDD 0x200,X
    DB $A2,$0A ; $FA1A BPL 0xf302
    DB $BE,$08 ; $FA1C LDA <0x8
    DB $B5 ; $FA1E MUL
    DB $C8 ; $FA1F NEGA
    DB $09,$0A ; $FA20 BMI 0xf308
    DB $A5,$08 ; $FA22 BEQ 0xf308
    DB $02,$5D ; $FA24 BRA 0xf35f
    DB $14,$08 ; $FA26 LDA <0x8
    DB $15 ; $FA28 MUL
    DB $65 ; $FA29 TSTA
    DB $A3,$57 ; $FA2A BMI 0xf35f
    DB $CE,$42 ; $FA2C LDB 0x2,U
    DB $4C,$10 ; $FA2E ANDB #0x10
    DB $04,$04 ; $FA30 BNE 0xf312
    DB $09,$7C ; $FA32 ADDA #0x7c
    DB $02,$02 ; $FA34 BRA 0xf314
    DB $09,$78 ; $FA36 ADDA #0x78
    DB $8F,$C4 ; $FA38 STA ,U
    DB $03,$08 ; $FA3A ADDA #0x8
    DB $8F,$44 ; $FA3C STA 0x4,U
    DB $64,$84 ; $FA3E LDD ,X
    DB $08,$0A ; $FA40 BPL 0xf328
    DB $14,$08 ; $FA42 LDA <0x8
    DB $1F ; $FA44 MUL
    DB $62 ; $FA45 NEGA
    DB $A9,$0A ; $FA46 BMI 0xf32e
    DB $0F,$08 ; $FA48 BEQ 0xf32e
    DB $A8,$37 ; $FA4A BRA 0xf35f
    DB $BE,$08 ; $FA4C LDA <0x8
    DB $B5 ; $FA4E MUL
    DB $C5 ; $FA4F TSTA
    DB $09,$31 ; $FA50 BMI 0xf35f
    DB $09,$78 ; $FA52 ADDA #0x78
    DB $85,$43 ; $FA54 STA 0x3,U
    DB $25,$47 ; $FA56 STA 0x7,U
    DB $8E,$42 ; $FA58 LDA 0x2,U
    DB $0C,$10 ; $FA5A ANDA #0x10
    DB $0F,$2E ; $FA5C BEQ 0xf368
    DB $2E,$43 ; $FA5E LDA 0x3,U
    DB $A6,$C0 ; $FA60 ANDA #0xc0
    DB $15,$12 ; $FA62 STA <0x12
    DB $84,$9F,$42,$11 ; $FA64 LDA [0x4211]
    DB $A3,$02 ; $FA68 ADDA #0x2
    DB $2F,$9F,$42,$11 ; $FA6A STA [0x4211]
    DB $13,$12 ; $FA6E ADDA <0x12
    DB $B5,$12 ; $FA70 STA <0x12
    DB $5D,$0D ; $FA72 STU <0xd
    DB $F4,$0E ; $FA74 LDB <0xe
    DB $D6 ; $FA76 LSRB
    DB $D6 ; $FA77 LSRB
    DB $95,$FA,$B0 ; $FA78 JSR high-page queue index/store
    DB $9A ; $FA7B NOP: preserve all native branch displacements
    DB $22,$12 ; $FA7C DEC <0x12
    DB $D4 ; $FA7E INCB
    DB $6F,$9F,$42,$11 ; $FA7F STB [0x4211]
    DB $B1,$48 ; $FA83 LEAU 0x8,U
    DB $28,$0C ; $FA85 DEC <0xc
    DB $92,$0E,$FF,$75 ; $FA87 LBNE 0xf2dc
    DB $B1 ; $FA8B RTS
    DB $8E,$43 ; $FA8C LDA 0x3,U
    DB $0C,$C0 ; $FA8E ANDA #0xc0
    DB $B5,$12 ; $FA90 STA <0x12
    DB $EE,$9F,$42,$11 ; $FA92 INC [0x4211]
    DB $24,$9F,$42,$11 ; $FA96 LDA [0x4211]
    DB $13,$12 ; $FA9A ADDA <0x12
    DB $BF,$12 ; $FA9C STA <0x12
    DB $57,$0D ; $FA9E STU <0xd
    DB $F4,$0E ; $FAA0 LDB <0xe
    DB $D6 ; $FAA2 LSRB
    DB $D6 ; $FAA3 LSRB
    DB $9F,$FA,$B0 ; $FAA4 JSR high-page queue index/store
    DB $90 ; $FAA7 NOP: preserve all native branch displacements
    DB $08,$D9 ; $FAA8 BRA 0xf35f
    ASSERT $ <= $FAAA
    DEFS $FAAA-$,$FF
    ASSERT $ == $FAAA ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_FAAA,NOVA_CHECKSUM_FAAB,NOVA_CHECKSUM_FAAC,NOVA_CHECKSUM_FAAD,NOVA_CHECKSUM_FAAE,NOVA_CHECKSUM_FAAF
    ASSERT $ == $FAB0
    DEFS $FAB0-$,$FF
    ASSERT $ == $FAB0
    DB $E9,$40 ; $FAB0 ADDB40h: outputs are in shared bank page1
    DB $65,$9F,$42,$11 ; $FAB2 STB [4211]: native queue store
    DB $BB ; $FAB6 RTS
    ASSERT $ <= $FAB7
    DEFS $FAB7-$,$FF
    ASSERT $ == $FAB7 ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_FAB7,NOVA_CHECKSUM_FAB8,NOVA_CHECKSUM_FAB9,NOVA_CHECKSUM_FABA,NOVA_CHECKSUM_FABB,NOVA_CHECKSUM_FABC,NOVA_CHECKSUM_FABD,NOVA_CHECKSUM_FABE,NOVA_CHECKSUM_FABF
    ASSERT $ == $FAC0
    DEFS $FAC0-$,$FF
    ASSERT $ == $FAC0
    DB $FC,$0F ; $FAC0 LDU native0118 post-player-shot cursor
    DB $B6,$40 ; $FAC2 PSHS U: retain original auxiliary input cursor
    DB $11,$C8,$68 ; $FAC4 LEAU68h,U: explicit0180 added-output base
    DB $3F,$F7,$90 ; $FAC7 JSR all10 bullets/all3 movers BEFORE optional stars
    DB $BD,$40 ; $FACA PULS U
    DB $F7,$0F ; $FACC STU original0118 cursor
    DB $BB,$C8,$20 ; $FACE LEAU20h,U: native auxiliary0138 input
    DB $5C,$F6,$3B ; $FAD1 JMP native first four auxiliary positions
    ASSERT $ <= $FAD4
    DEFS $FAD4-$,$FF
    ASSERT $ == $FAD4 ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_FAD4,NOVA_CHECKSUM_FAD5,NOVA_CHECKSUM_FAD6,NOVA_CHECKSUM_FAD7,NOVA_CHECKSUM_FAD8,NOVA_CHECKSUM_FAD9,NOVA_CHECKSUM_FADA,NOVA_CHECKSUM_FADB,NOVA_CHECKSUM_FADC,NOVA_CHECKSUM_FADD,NOVA_CHECKSUM_FADE,NOVA_CHECKSUM_FADF
    ASSERT $ == $FAE0
    DEFS $FAE0-$,$FF
    ASSERT $ == $FAE0
    DB $84,$41 ; $FAE0 LDA native auxiliary piece code
    DB $03,$26 ; $FAE2 CMPA native one-pixel star
    DB $04,$0B ; $FAE4 BNE retain unrelated auxiliary artwork
    DB $24,$42 ; $FAE6 LDA auxiliary attributes
    DB $AD,$20 ; $FAE8 BITA high sprite-bank bit
    DB $AE,$05 ; $FAEA BNE retain bank1 artwork
    DB $95,$FB,$50 ; $FAEC JSR native regional room check
    DB $AC,$05 ; $FAEF BCC full: optional star yields to gameplay
    DB $4E,$9F,$42,$11 ; $FAF1 INC [4211]: original prefix append
    DB $1B ; $FAF5 RTS to unchanged original queue store
    DB $B0,$62 ; $FAF6 LEAS2,S: discard only this helper return
    DB $56,$F4,$63 ; $FAF8 JMP next optional piece / native loop advance
    ASSERT $ <= $FAFB
    DEFS $FAFB-$,$FF
    ASSERT $ == $FAFB ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_FAFB,NOVA_CHECKSUM_FAFC,NOVA_CHECKSUM_FAFD,NOVA_CHECKSUM_FAFE,NOVA_CHECKSUM_FAFF,NOVA_CHECKSUM_FB00,NOVA_CHECKSUM_FB01,NOVA_CHECKSUM_FB02,NOVA_CHECKSUM_FB03,NOVA_CHECKSUM_FB04,NOVA_CHECKSUM_FB05,NOVA_CHECKSUM_FB06,NOVA_CHECKSUM_FB07,NOVA_CHECKSUM_FB08,NOVA_CHECKSUM_FB09,NOVA_CHECKSUM_FB0A
    DB NOVA_CHECKSUM_FB0B,NOVA_CHECKSUM_FB0C,NOVA_CHECKSUM_FB0D,NOVA_CHECKSUM_FB0E,NOVA_CHECKSUM_FB0F
    ASSERT $ == $FB10
    DEFS $FB10-$,$FF
    ASSERT $ == $FB10
    DB $84,$C8,$21 ; $FB10 LDA native auxiliary piece code
    DB $03,$26 ; $FB13 CMPA native one-pixel star
    DB $04,$0C ; $FB15 BNE retain unrelated auxiliary artwork
    DB $24,$C8,$22 ; $FB17 LDA auxiliary attributes
    DB $0D,$20 ; $FB1A BITA high sprite-bank bit
    DB $0E,$05 ; $FB1C BNE retain bank1 artwork
    DB $35,$FB,$50 ; $FB1E JSR native regional room check
    DB $06,$05 ; $FB21 BCC full: optional star yields to gameplay
    DB $EE,$9F,$42,$11 ; $FB23 INC [4211]: original prefix append
    DB $BB ; $FB27 RTS to unchanged original queue store
    DB $1A,$62 ; $FB28 LEAS2,S: discard only this helper return
    DB $F6,$F4,$82 ; $FB2A JMP next optional piece / native loop advance
    ASSERT $ <= $FB2D
    DEFS $FB2D-$,$FF
    ASSERT $ == $FB2D ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_FB2D,NOVA_CHECKSUM_FB2E,NOVA_CHECKSUM_FB2F,NOVA_CHECKSUM_FB30,NOVA_CHECKSUM_FB31,NOVA_CHECKSUM_FB32,NOVA_CHECKSUM_FB33
    ASSERT $ == $FB34
    DEFS $FB34-$,$FF
    ASSERT $ == $FB34
    DB $B4,$11 ; $FB34 LDA display queue page
    DB $DD ; $FB36 CLRB
    DB $9D,$01 ; $FB37 TFR D,X
    DB $AE,$17 ; $FB39 LDA native regional cap
    DB $35,$FB,$62 ; $FB3B JSR clamp one bucket and advance X
    DB $0E,$29 ; $FB3E LDA native regional cap
    DB $9F,$FB,$62 ; $FB40 JSR clamp one bucket and advance X
    DB $3F,$FB,$62 ; $FB43 JSR clamp one bucket and advance X
    DB $04,$17 ; $FB46 LDA native regional cap
    DB $95,$FB,$62 ; $FB48 JSR clamp one bucket and advance X
    DB $F6,$F0,$CF ; $FB4B JMP original display selection
    DEFS $FB50-$,$FF
    ASSERT $ == $FB50
    DB $84,$9F,$42,$11 ; $FB50 LDA selected regional queue prefix count
    DB $F4,$12 ; $FB54 LDB prefix offset00/40/80/C0
    DB $49,$40 ; $FB56 ADDB40h
    DB $ED,$80 ; $FB58 BITB80h: middle regions
    DB $AF,$03 ; $FB5A BEQ outer region
    DB $A9,$29 ; $FB5C CMPA41: carry means room
    DB $B1 ; $FB5E RTS
    DB $09,$17 ; $FB5F CMPA23: carry means room
    DB $1B ; $FB61 RTS
    DEFS $FB62-$,$FF
    ASSERT $ == $FB62
    DB $23,$84 ; $FB62 CMPA ,X
    DB $06,$02 ; $FB64 BCC within cap
    DB $25,$84 ; $FB66 STA ,X
    DB $18,$88,$40 ; $FB68 LEAX 64,X
    DB $B1 ; $FB6B RTS
    DEFS $FB70-$,$FF
    ASSERT $ == $FB70
    DB $84,$42 ; $FB70 LDA popup attributes
    DB $02,$48 ; $FB72 SUBA48h
    DB $A6,$BF ; $FB74 ANDA BFh: exact native48/88 popup attributes
    DB $A4,$50 ; $FB76 BNE preserve ordinary converter
    DB $8E,$41 ; $FB78 LDA sprite code
    DB $09,$2A ; $FB7A CMPA first native score glyph
    DB $0D,$4A ; $FB7C BLO unrelated artwork
    DB $09,$30 ; $FB7E CMPA end native score glyphs
    DB $07,$10 ; $FB80 BLO native500..3000 popup
    DB $03,$56 ; $FB82 CMPA added progressive score glyph
    DB $05,$0C ; $FB84 BEQ score popup
    DB $03,$57 ; $FB86 CMPA added progressive score glyph
    DB $0F,$08 ; $FB88 BEQ score popup
    DB $09,$81 ; $FB8A CMPA added progressive score glyph
    DB $0F,$04 ; $FB8C BEQ score popup
    DB $09,$95 ; $FB8E CMPA5000 glyph
    DB $04,$36 ; $FB90 BNE unrelated artwork
    DB $64,$C4 ; $FB92 LDB radius parameter
    DB $05,$32 ; $FB94 BEQ retain hidden/expired output
    DB $0C,$E0,$00 ; $FB96 LDX native radial table
    DB $67 ; $FB99 CLRA
    DB $2E,$8B ; $FB9A LDA D,X: actual radius
    DB $BF,$08 ; $FB9C STA existing native radial scratch
    DB $06,$E6,$00 ; $FB9E LDX native sine table
    DB $C4,$43 ; $FBA1 LDB angle
    DB $CD ; $FBA3 CLRA
    DB $7A ; $FBA4 LSLB
    DB $6B ; $FBA5 ROLA
    DB $B2,$8B ; $FBA6 LEAX D,X
    DB $95,$FB,$CC ; $FBA8 JSR signed component clamped to[-100,+100]
    DB $03,$7C ; $FBAB ADDA124: raw coordinate24..224
    DB $8F,$C4 ; $FBAD STA ,U
    DB $03,$08 ; $FBAF ADDA8: native unused second half
    DB $85,$44 ; $FBB1 STA4,U
    DB $B2,$89,$FE,$00 ; $FBB3 LEAX-512,X: cosine table
    DB $3F,$FB,$CC ; $FBB7 JSR bounded signed component
    DB $03,$78 ; $FBBA ADDA120: raw coordinate20..220
    DB $8F,$43 ; $FBBC STA3,U
    DB $2F,$47 ; $FBBE STA7,U
    DB $8C,$E4 ; $FBC0 LDX ,S: originating converter continuation
    DB $B2,$88,$55 ; $FBC2 LEAX55h,X: F334 or FA58 queue tail
    DB $8D,$E4 ; $FBC5 STX ,S: skip native projection/drop gates for popup only
    DB $BB ; $FBC7 RTS into unchanged native/added queue tail
    DB $A6,$E0,$00 ; $FBC8 LDX E000: replay displaced native instruction
    DB $B1 ; $FBCB RTS into unchanged ordinary geometry
    DB $CE,$01 ; $FBCC LDB1,X: native magnitude
    DB $1E,$08 ; $FBCE LDA radius
    DB $1F ; $FBD0 MUL: high byte is unsigned magnitude, before any wrap
    DB $A3,$64 ; $FBD1 CMPA100 pixels
    DB $A1,$02 ; $FBD3 BLS within safe rectangle
    DB $A4,$64 ; $FBD5 LDA100
    DB $EF,$84 ; $FBD7 TST ,X: native sign
    DB $02,$01 ; $FBD9 BPL positive component
    DB $C8 ; $FBDB NEGA
    DB $11 ; $FBDC RTS
    DEFS $FBDD-$,$FF
    ASSERT $ == $FBDD
    DB $02,$1B ; $FBDD BPL no launch
    DB $97,$89 ; $FBDF TFR A,B
    DB $A6,$03 ; $FBE1 ANDA piece count
    DB $15,$0C ; $FBE3 STA native converter count
    DB $E6,$18 ; $FBE5 ANDB offset 0,8,16
    DB $34,$67,$00 ; $FBE7 LDA build bank
    DB $C0 ; $FBEA ASLA
    DB $00,$63 ; $FBEB EORA 63 selects display page 61 or 63
    DB $37,$03 ; $FBED TFR D,U
    DB $CC ; $FBEF LSRA
    DB $A9,$34 ; $FBF0 ADDA 34 selects queue page 64 or 65
    DB $15,$11 ; $FBF2 STA native queue page
    DB $9F,$F3,$86 ; $FBF4 JSR project and enqueue launch
    DB $FC,$FB,$34 ; $FBF7 JMP enforce native caps
    DB $F6,$F0,$CF ; $FBFA JMP native bank selection
    DEFS $FC00-$,$FF
    ASSERT $ == $FC00
