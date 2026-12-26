; Generated typed opcode declarations; operands remain raw.
    DB $FD,$67,$F7 ; $F747 CLR cold/IRQ bootstrap context; IRQ still disabled
    DB $3E,$67,$F6 ; $F74A LDA bootstrap request
    DB $0E,$09 ; $F74D BNE requested page
    DB $3E,$67,$F0 ; $F74F LDA native diagnostic request
    DB $03,$01 ; $F752 CMPA1
    DB $05,$1B ; $F754 BEQ retain standalone native diagnostic boot
    DB $A2,$F2 ; $F756 BRA await bootstrap request with IRQ masked
    DB $95,$F7,$D5 ; $F758 JSR bounded source/target/count selector for six boot pages
    DB $2E,$80 ; $F75B LDA ,X+
    DB $8F,$C0 ; $F75D STA ,U+
    DB $D2 ; $F75F DECB
    DB $04,$F9 ; $F760 BNE copy loop
    DB $34,$67,$F6 ; $F762 LDA completed request number
    DB $5D,$67,$F6 ; $F765 CLR request: acknowledge only after the complete copy
    DB $A9,$03 ; $F768 CMPA3: final resident page acknowledged after pages1,2,4
    DB $AE,$DE ; $F76A BNE await next page
    DB $9E,$67,$F7 ; $F76C LDA bootstrap call context
    DB $AE,$4F ; $F76F BNE continue existing IRQ after warm main reset
    DB $A4,$01 ; $F771 LDA1: replay native IRQ enable after all three pages
    DB $35,$20,$00 ; $F773 STA native IRQ mask
    DB $FC,$F0,$B6 ; $F776 JMP unchanged foreground idle loop, not RTI
    ASSERT $ <= $F779
    DEFS $F779-$,$FF
    ASSERT $ == $F779 ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_F779,NOVA_CHECKSUM_F77A,NOVA_CHECKSUM_F77B,NOVA_CHECKSUM_F77C,NOVA_CHECKSUM_F77D,NOVA_CHECKSUM_F77E,NOVA_CHECKSUM_F77F,NOVA_CHECKSUM_F780,NOVA_CHECKSUM_F781,NOVA_CHECKSUM_F782,NOVA_CHECKSUM_F783,NOVA_CHECKSUM_F784,NOVA_CHECKSUM_F785,NOVA_CHECKSUM_F786,NOVA_CHECKSUM_F787,NOVA_CHECKSUM_F788
    DB NOVA_CHECKSUM_F789,NOVA_CHECKSUM_F78A,NOVA_CHECKSUM_F78B,NOVA_CHECKSUM_F78C,NOVA_CHECKSUM_F78D,NOVA_CHECKSUM_F78E,NOVA_CHECKSUM_F78F
    ASSERT $ == $F790
    DEFS $F790-$,$FF
    ASSERT $ == $F790
    DB $94,$67,$FD ; $F790 LDA native death/shot suppression flag
    DB $A4,$09 ; $F793 BNE skip frozen bullets during death
    DB $A4,$0A ; $F795 LDA10 enemy bullets
    DB $15,$0C ; $F797 STA native conversion count
    DB $95,$F3,$86 ; $F799 JSR native four-byte polar converter
    DB $08,$03 ; $F79C BRA extra movers
    DB $BB,$C8,$28 ; $F79E LEAU40,U
    DB $11,$48 ; $F7A1 LEAU gap,U: skip retired bullet views to01B0
    DB $04,$03 ; $F7A3 LDA3 extra movers
    DB $B5,$0C ; $F7A5 STA native conversion count
    DB $FC,$FA,$00 ; $F7A7 JMP relocated paired converter
    ASSERT $ <= $F7AA
    DEFS $F7AA-$,$FF
    ASSERT $ == $F7AA ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_F7AA,NOVA_CHECKSUM_F7AB,NOVA_CHECKSUM_F7AC,NOVA_CHECKSUM_F7AD,NOVA_CHECKSUM_F7AE,NOVA_CHECKSUM_F7AF,NOVA_CHECKSUM_F7B0,NOVA_CHECKSUM_F7B1,NOVA_CHECKSUM_F7B2,NOVA_CHECKSUM_F7B3,NOVA_CHECKSUM_F7B4,NOVA_CHECKSUM_F7B5,NOVA_CHECKSUM_F7B6,NOVA_CHECKSUM_F7B7,NOVA_CHECKSUM_F7B8,NOVA_CHECKSUM_F7B9
    DB NOVA_CHECKSUM_F7BA,NOVA_CHECKSUM_F7BB,NOVA_CHECKSUM_F7BC,NOVA_CHECKSUM_F7BD,NOVA_CHECKSUM_F7BE,NOVA_CHECKSUM_F7BF
    ASSERT $ == $F7C0
    DEFS $F7C0-$,$FF
    ASSERT $ == $F7C0
    DB $94,$67,$F6 ; $F7C0 LDA bootstrap request during ordinary IRQ wait
    DB $A5,$08 ; $F7C3 BEQ native ready gate
    DB $A4,$01 ; $F7C5 LDA1: IRQ context must finish through the original RTI
    DB $35,$67,$F7 ; $F7C7 STA bootstrap context
    DB $F6,$F7,$4A ; $F7CA JMP common page-copy poll, preserving IRQ context
    DB $9E,$67,$01 ; $F7CD LDA original main-ready flag
    DB $05,$EE ; $F7D0 BEQ poll
    DB $FC,$FB,$DD ; $F7D2 JMP decode launch request before loading the display list
    DEFS $F7D5-$,$FF
    ASSERT $ == $F7D5
    DB $68 ; $F7D5 DECA: request1..6
    DB $CA ; $F7D6 ASLA: word offset
    DB $0C,$F7,$F3 ; $F7D7 LDX raw source pointer table
    DB $26,$86 ; $F7DA LDX A,X
    DB $E6,$66,$00 ; $F7DC LDU standard staging page
    DB $D7 ; $F7DF CLRB:256 bytes
    DB $AE,$FD,$84 ; $F7E0 CMPX shared tuning source
    DB $A4,$06 ; $F7E3 BNE standard/private source
    DB $EC,$67,$20 ; $F7E5 LDU tuning code above native handshakes
    DB $EE,$D0 ; $F7E8 LDB208: stop before native67F0 flags
    DB $B1 ; $F7EA RTS
    DB $04,$FE,$54 ; $F7EB CMPX private tuning source
    DB $AE,$02 ; $F7EE BNE full page
    DB $E4,$00 ; $F7F0 LDB0:256 bytes private work-RAM code
    DB $BB ; $F7F2 RTS
    DB $F8,$00,$F9,$00,$FC,$00,$FD,$00,$FD,$84,$FE,$54 ; $F7F3 Raw source addresses, never encrypted
    ASSERT $ <= $F7FF
    DEFS $F7FF-$,$FF
    ASSERT $ == $F7FF ; Non-executed checksum padding.
    DB NOVA_CHECKSUM_F7FF
    ASSERT $ == $F800
    DEFS $F800-$,$FF
    ASSERT $ == $F800
