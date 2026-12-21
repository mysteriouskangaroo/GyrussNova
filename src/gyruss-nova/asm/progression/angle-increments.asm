; Generated one/two-tick displacement. ADD HL preserves Z.
    JR Z,ANGLE_SINGLE
    ADD HL,DE
    ADD HL,DE
ANGLE_SINGLE:
    ADD HL,DE
    ADD HL,DE
