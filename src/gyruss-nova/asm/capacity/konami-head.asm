; Generated typed opcode declarations; operands remain raw.
    DB $FD,$67,$F7 ; $F747 CLR cold/IRQ bootstrap context; IRQ still disabled
    DB $3E,$67,$F6 ; $F74A LDA bootstrap request
    DB $0E,$09 ; $F74D BNE requested page
    DB $3E,$67,$F0 ; $F74F LDA native diagnostic request
    DB $03,$01 ; $F752 CMPA1
    DB $05,$24 ; $F754 BEQ retain standalone native diagnostic boot
    DB $A2,$F2 ; $F756 BRA await bootstrap request with IRQ masked
    DB $E6,$66,$00 ; $F758 LDU shared staging page
    DB $06,$F8,$00 ; $F75B LDX Z80 code page1
    DB $C2 ; $F75E DECA
    DB $AF,$03 ; $F75F BEQ copy page1
    DB $AC,$F9,$00 ; $F761 LDX Z80 code page2
    DB $7D ; $F764 CLRB:256 bytes
    DB $84,$80 ; $F765 LDA ,X+
    DB $25,$C0 ; $F767 STA ,U+
    DB $72 ; $F769 DECB
    DB $AE,$F9 ; $F76A BNE copy loop
    DB $9E,$67,$F6 ; $F76C LDA completed request number
    DB $F7,$67,$F6 ; $F76F CLR request: acknowledge only after the complete copy
    DB $C8 ; $F772 DECA
    DB $A5,$D5 ; $F773 BEQ await page2
    DB $94,$67,$F7 ; $F775 LDA bootstrap call context
    DB $0E,$08 ; $F778 BNE continue existing IRQ after warm main reset
    DB $0E,$01 ; $F77A LDA1: replay native IRQ enable after both pages
    DB $9F,$20,$00 ; $F77C STA native IRQ mask
    DB $F6,$F0,$B6 ; $F77F JMP unchanged foreground idle loop, not RTI
    DB $FC,$F7,$C0 ; $F782 JMP warm IRQ/main-ready polling
    DEFS $F790-$,$FF
    ASSERT $ == $F790
    DB $94,$67,$FD ; $F790 LDA native death/shot suppression flag
    DB $A4,$09 ; $F793 BNE skip frozen bullets during death
    DB $A4,$0A ; $F795 LDA10 enemy bullets
    DB $15,$0C ; $F797 STA native conversion count
    DB $95,$F3,$86 ; $F799 JSR native four-byte polar converter
    DB $08,$03 ; $F79C BRA extra movers
    DB $BB,$C8,$28 ; $F79E LEAU40,U
    DB $11,$48 ; $F7A1 LEAU8,U: skip retired bullet views to01B0
    DB $04,$03 ; $F7A3 LDA3 extra movers
    DB $B5,$0C ; $F7A5 STA native conversion count
    DB $FC,$FA,$00 ; $F7A7 JMP relocated paired converter
    DEFS $F7C0-$,$FF
    ASSERT $ == $F7C0
    DB $94,$67,$F6 ; $F7C0 LDA bootstrap request during ordinary IRQ wait
    DB $A5,$08 ; $F7C3 BEQ native ready gate
    DB $A4,$01 ; $F7C5 LDA1: IRQ context must finish through the original RTI
    DB $35,$67,$F7 ; $F7C7 STA bootstrap context
    DB $F6,$F7,$4A ; $F7CA JMP common page-copy poll, preserving IRQ context
    DB $9E,$67,$01 ; $F7CD LDA original main-ready flag
    DB $05,$EE ; $F7D0 BEQ poll
    DB $FC,$F0,$CF ; $F7D2 JMP original IRQ bank selection
    DEFS $F800-$,$FF
    ASSERT $ == $F800
