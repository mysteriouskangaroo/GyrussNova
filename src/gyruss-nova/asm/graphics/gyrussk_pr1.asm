; Konami Gyruss (1983): physical chip gyrussk.pr1; region proms.
; Mapped origin $0020; exact capacity 256 bytes.
; Initial byte reconstruction, not a fully analyzed program.
; Build with SjASMPlus. No supplied binary is read during assembly.
; Graphics/PROM storage, not executable Z80 instructions.
    ORG $0020
CHIP_GYRUSSK_PR1_START:
    DB $00,$0F,$05,$06,$07,$0F,$05,$05,$06,$05,$00,$06,$07,$0F,$0D,$01 ; $0020
    DB $00,$0F,$05,$00,$00,$05,$06,$07,$07,$00,$00,$06,$07,$0F,$0D,$01 ; $0030
    DB $00,$0F,$05,$06,$07,$0F,$05,$05,$06,$05,$03,$06,$07,$0F,$0D,$01 ; $0040
    DB $00,$0F,$05,$00,$00,$05,$06,$07,$07,$00,$03,$06,$07,$0F,$0D,$01 ; $0050
    DB $00,$0C,$0D,$05,$07,$0E,$00,$00,$00,$00,$0F,$00,$00,$08,$00,$07 ; $0060
    DB $00,$0F,$0C,$0D,$0E,$06,$00,$00,$00,$00,$00,$0F,$00,$09,$00,$06 ; $0070
    DB $00,$04,$05,$06,$07,$0C,$00,$00,$00,$00,$00,$00,$00,$0A,$00,$05 ; $0080
    DB $00,$08,$09,$0A,$0B,$0C,$00,$00,$00,$00,$00,$00,$00,$0B,$00,$04 ; $0090
    DB $00,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$0B,$0C,$0D,$0E,$0F ; $00A0
    DB $00,$0F,$0F,$0F,$0D,$01,$02,$03,$04,$05,$06,$07,$08,$09,$0A,$03 ; $00B0
    DB $00,$0F,$04,$06,$0E,$0E,$0E,$0E,$0A,$0A,$0A,$0A,$07,$07,$07,$07 ; $00C0
    DB $00,$01,$0A,$0F,$0B,$0B,$0B,$0B,$07,$07,$07,$07,$0E,$0E,$0E,$0E ; $00D0
    ; Damaged armor. Parked poses use pens 2, 3 and 5. Both tips (3)
    ; stay green at full brightness. Reserve navy (4) for the dive art.
    DB $00,$04,$03,$03,$07,$0D,$0D,$0D,$09,$09,$09,$09,$06,$06,$06,$06 ; $00E0
    ; Palette D, pens 2..4 for green center armor.
    DB $00,$03,$04,$03,$03,$0A,$0A,$0A,$06,$06,$06,$06,$0D,$0D,$0D,$0D ; $00F0
    DB $00,$09,$0C,$02,$0F,$0C,$0D,$0E,$08,$09,$0A,$0B,$04,$05,$06,$07 ; $0100
    DB $00,$01,$02,$03,$08,$09,$0A,$0B,$04,$05,$06,$07,$0F,$0C,$0D,$0E ; $0110
    ASSERT $ == $0120
