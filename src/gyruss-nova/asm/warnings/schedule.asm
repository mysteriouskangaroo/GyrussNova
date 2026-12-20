; Existing retired ASCII staff-credit metadata, ending before the native text
; record at1F1C. No new ROM/RAM pages.0461 removes only the appearing group's cue.
    ASSERT $ == $1EE5
ENTRY_APPEARANCE_FORWARD:
    PUSH IX
    LD A,($9B02)
    AND A
    CALL Z,$56E7 ; Remove this group's cue, never the next queued group's cue.
    POP IX
    LD HL,$9E98
    LD A,(HL)
    AND A
    JR Z,ENTRY_APPEARANCE_DONE
    DEC (HL)
ENTRY_APPEARANCE_DONE:
    JP $26EF ; Original route initialization, on the original appearance frame.
    DEFS $1F02-$,$00
    ASSERT $ == $1F02
; One lifetime per queued preview. Eligibility uses the actual unappeared count;
; no route-duration prediction, pending-delay sentinel or rapid-clear override.
ENTRY_QUEUE_TIMER:
    XOR A
    LD ($9B2C),A
    RET
    DEFS $1F08-$,$00
ENTRY_START_LIFETIME:
    LD A,100 ; Conservative update budget; live tests enforce <=151 video frames.
    LD ($9B2C),A
    JP $4ABB ; First draw; later NMIs decrement the one shared lifetime.
    ASSERT $ <= $1F1C
