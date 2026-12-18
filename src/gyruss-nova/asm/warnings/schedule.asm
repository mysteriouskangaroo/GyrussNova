; Existing retired staff-credit metadata; no new ROM/RAM pages.
;0461 forwards every actual native appearance here, once per entering actor.
    ASSERT $ == $1EE5
ENTRY_APPEARANCE_FORWARD:
    PUSH IX
    LD A,($9B02)
    AND A
    CALL Z,$56E7 ; Remove this group's cue, never the next queued group's cue.
    POP IX
    LD HL,$9E98 ; Retired mover-view hole, outside all graphics copies/scans.
    LD A,(HL)
    AND A
    JR Z,ENTRY_APPEARANCE_COUNTED
    DEC (HL) ; Saturate: native secondary entries do not own this counter.
ENTRY_APPEARANCE_COUNTED:
    LD A,61
    LD ($9B2C),A ; This NMI consumes one tick;60 subsequent video frames = ~0.99s.
    JP $26EF ; Original route initialization, on the original appearance frame.
    ASSERT $ == $1F00
ENTRY_PUBLISH_FORWARD:
    LD A,($9B0E)
    CP 3
    RET NZ ; Deferred geometry must finish first.
    LD A,($9E98)
    AND A
    RET NZ ; No cue between widely spaced launches; wait for the last member.
    LD A,($9B2C)
    AND A
    RET NZ
    JP $03B8
    ASSERT $ <= $1F15
