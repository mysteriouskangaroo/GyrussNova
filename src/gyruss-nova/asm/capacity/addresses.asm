; Capacity experiment: existing physical RAM, no extra sockets or clocks.
    INCLUDE "../capacity/slots.asm"
CAP_SCHEDULE EQU $9A00
CAP_SELECT EQU $9A58
CAP_BODY EQU $9A81
CAP_HIT_SINGLE EQU $9A9B
CAP_HIT_PAIR EQU $9A9B ; Identical native single/paired suffix scan shares one body.
CAP_WARNING_RAPID EQU $9AAB ; Reuses the former duplicate16-byte scan, same bootstrap.
CAP_COPY EQU $9ABB
CAP_COHORT EQU $9AD1
CAP_DENSITY_TABLE EQU $9F1A ;132 immutable data bytes; ends9F9D, below observed stack9FC8.
CAP_CLEAN EQU $9B68
CAP_SHOT_CLEAN_TAIL EQU $9B79 ; Enter with A0,HL9E50,DE4,B10; retain routed enemies.
CAP_DEATH_SHOTS EQU $2C28
CAP_WAIT EQU $9B8F
CAP_CAPTURE EQU $9BA7
CAP_BULLET_LIMIT EQU $9BB0
CAP_NATIVE_SCAN EQU $9BD0
CAP_LOAD_PROFILE EQU $9ADB
CAP_PROFILE_COPY EQU $9A76
CAP_BOOT_EXTRA EQU $9BE6
CAP_REQUEST EQU $9EA8
CAP_REQUEST_VIEW EQU $9EAA
CAP_STAR_QUOTA EQU $9EAC
CAP_STAR_FRAME EQU $9EB0
; Three data bytes in the existing allocated9E00..9EAF block, after star quota.
CAP_NATIVE_MAX EQU $9EAD ; Low nibble native prefix; bit6 mixed chance patterns and planet art; spacing uses9F96..9F9B; bit7 random formations.
CAP_EXTRA_MAX EQU $9EAE ; Enabled private center-attack slots0..2.
CAP_SHOT_MAX EQU $9EAF ; Global enemy-shot ceiling0..10.
; Third on-board bootstrap page remains resident in existing shared staging RAM.
PROG_VECTOR_LOOKUP EQU $A600
PROG_FIRE_GATE EQU $A660
PROG_BONUS_EXTRA EQU $A680 ; Retired alias; now SPEED_CLOCK, never extra displacement.
PROG_STAGE_PREP EQU $A6B0
PROG_INIT EQU $3349
PROG_ENTRY_CACHE EQU $9F18 ; Retired vector caches now hold P1/P2 attack dividers.
PROG_ENEMY_CACHE EQU $9F19
PROG_BOOT EQU $06CB
SPEED_CHANCE_RENDER EQU $51F2
CHANCE_ART_MASK EQU $524C
PROG_EARLY_PREP EQU $41D3
PROG_FIRE_BITS EQU $9F10

; Geometry-preserving per-actor clocks; retired fifth private actor data.
SPEED_REAL EQU $9E40
SPEED_EXTRA EQU $9E41 ; Boolean intermediate-tick flag, never a tick count.
SPEED_ENTRY_FRACTION EQU $9E42
SPEED_ENTRY_TICKS EQU $9E43
SPEED_ENEMY_FRACTION EQU $9E46
SPEED_ENEMY_TICKS EQU $9E47
SPEED_ENTRY_RATE EQU $9E4A
SPEED_ENEMY_RATE EQU $9E4B
SPEED_FIRE EQU $A64B
SPEED_RESTORE EQU $A659
SPEED_CLOCK EQU $A680
SPEED_ACTOR EQU $A6BB
ACTOR_LOOP EQU $A6E9 ; Multi-tick fallback in the scaled build only.
SPEED_FRAME EQU $4F80
SPEED_ENTRY_RATE_PREP EQU $0BBC
