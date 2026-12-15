; Native parameter phases1 and2 shared a pointer in every row.
; Four bytes/row preserve all records and release422B..4250 for direction.
    DW $232A,$42BE
    DW $42CD,$42CD
    DW $2C37,$2C46
    DW $4338,$4364
    DW $437F,$437F
    DW $438E,$438E
    DW $4ADA,$4ADA
    DW $43E5,$4419
    DW $396D,$396D
    DW $397C,$397C
    DW $39A2,$39A2
    DW $4428,$4428
    DW $4437,$4437
    DW $4465,$2073
    DW $2082,$2082
    DW $2091,$2091
    DW $20A0,$20A0
    DW $20AF,$20AF
    DW $20AF,$20AF
    ASSERT $ == $422B
