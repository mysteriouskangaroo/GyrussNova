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
    ASSERT $ == $1EFB
; Native-only live actor continuation from 4905, after testing FF.
; Count the actor once, then enter 0BEC after its duplicate activity test.
    LD HL,$922E
    INC (HL)
    JP $0BF6
    ASSERT $ == $1F02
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
    ASSERT $ == $1F10
; The old padding fits the frame-dependent bullet art base. Called once
; per update batch and once for each newly created shot. Preserves B.
SHOT_ART_PHASE:
    LD A,($9400)
    RRCA
    RRCA
    RRCA
    AND 1
    ADD A,$3E
    LD C,A
    RET
    ASSERT $ == $1F1C
