; Konami Gyruss (1983): physical chip gyrussk.pr2; region proms.
; Mapped origin $0120; exact capacity 256 bytes.
; Initial byte reconstruction, not a fully analyzed program.
; Build with SjASMPlus. No supplied binary is read during assembly.
; Graphics/PROM storage, not executable Z80 instructions.
    ORG $0120
CHIP_GYRUSSK_PR2_START:
    DB $00,$04,$03,$02,$00,$03,$02,$01,$00,$06,$0E,$0D,$00,$09,$04,$05 ; $0120
    DB $00,$04,$05,$0D,$00,$0F,$0E,$0D,$00,$0C,$0A,$0B,$05,$02,$04,$03 ; $0130
    DB $03,$07,$05,$04,$00,$09,$08,$04,$00,$0D,$0E,$0B,$00,$0A,$0D,$0B ; $0140
    DB $00,$0D,$0A,$0E,$00,$08,$07,$06,$00,$09,$08,$07,$00,$05,$04,$03 ; $0150
    DB $00,$06,$0E,$0D,$00,$03,$04,$05,$00,$0D,$0E,$0F,$00,$05,$01,$03 ; $0160
    DB $00,$08,$0A,$0D,$00,$04,$0D,$0E,$00,$07,$0B,$0F,$00,$0B,$0C,$07 ; $0170
    DB $00,$03,$05,$08,$00,$06,$03,$09,$00,$02,$0F,$0A,$00,$01,$0E,$0B ; $0180
    DB $00,$06,$0A,$0C,$00,$02,$08,$0D,$00,$06,$03,$0E,$00,$09,$0A,$0F ; $0190
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $01A0
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $01B0
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $01C0
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $01D0
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $01E0
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $01F0
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $0200
    DB $0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F ; $0210
    ASSERT $ == $0220
