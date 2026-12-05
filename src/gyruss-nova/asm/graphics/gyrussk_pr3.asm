; Konami Gyruss (1983): physical chip gyrussk.pr3; region proms.
; Mapped origin $0000; exact capacity 32 bytes.
; Initial byte reconstruction, not a fully analyzed program.
; Build with SjASMPlus. No supplied binary is read during assembly.
; Graphics/PROM storage, not executable Z80 instructions.
    ORG $0000
CHIP_GYRUSSK_PR3_START:
    DB $00,$07,$3F,$38,$F8,$E8,$D8,$90,$27,$1E,$15,$0C,$AD,$A4,$5B,$FF ; $0000
    DB $00,$37,$2E,$25,$1C,$13,$15,$0C,$03,$02,$60,$B0,$58,$F6,$A4,$52 ; $0010
    ASSERT $ == $0020
