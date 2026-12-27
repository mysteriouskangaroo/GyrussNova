; The native and private contact scans share one projectile pass.
; $5946 seeds Z in AF' on every invocation. The first match tests all
; volleys, consuming each hit. No target or projectile moves before the
; remaining contacts, so a surviving miss cannot become a hit here.
; Keep checking every body, including the one that triggered this call.
BODY_VOLLEYS_ONCE:
    EX AF,AF'
    CALL Z,$0258
    OR 1 ; Record completion even if the last volley returned zero.
    EX AF,AF'
    RET
    ASSERT $ == $5411
PREPARE_SECONDARY:
    CALL $5399
    JP UNPACK_BATCH
OFFER_NO:
    DW $8719
    DB $29,$B2,$9E ; NO
OFFER_YES:
    DW $8599
    DB $B0,$FF,$C1,$9E ; YES
