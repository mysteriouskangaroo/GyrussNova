; Generated one/two-tick displacement. ADD HL preserves Z.
    JR Z,RADIUS_SINGLE
    ADD HL,BC
    ADD HL,BC
RADIUS_SINGLE:
    ADD HL,BC
    ADD HL,BC
