; Konami Gyruss (1983): physical gyrussk.1, maincpu $0000-$1FFF.
; Partial instruction reconstruction with reviewed labels; unknown storage remains DB.
; Source-built analysis only. See GAME_RULE_TRACES.md and tools/analysis-labels.tsv.
    INCLUDE "../capacity/addresses.asm"
    INCLUDE "../encounter/addresses.asm"
    ORG $0000

; JP04EA enters native startup. Physical chip image, no emulator-only startup patch.
RESET:
    JP 0x04ea ; $0000 | C3EA04
    DB $FF,$FF,$FF,$04,$4B,$85,$6F,$30,$01,$24,$7E,$C9,$4F,$87,$DF,$5E ; $0003
    DB $23,$56,$23,$C9,$4E,$85,$6F,$D0,$24,$C9,$FF,$FF,$41,$7B,$D6,$20 ; $0013
    DB $5F,$D0,$15,$C9,$4D,$7B,$C6,$20,$5F,$D0,$14,$C9,$49 ; $0023

; POP HL; index inline little-endian pointer via RST10; EX DE,HL; JP(HL). Caller tables are data.
INLINE_WORD_TABLE_DISPATCH:
    DB $E1,$D7,$EB,$E9,$FF,$FF,$FF,$FF,$E5,$26,$95,$3A,$32,$94,$6F,$CB ; $0030
    DB $7E,$28,$0A,$72,$2C,$73,$2C,$7D,$E6,$3F,$32,$32,$94,$E1,$C9 ; $0040
;004F-005F is unreachable vector padding. Native05C9's XOR starts0060;
; no original absolute reader/table pointer targets this padding. Full sum remains.
ENTRY_TRY_QUEUE:
    LD A,($9B03)
    LD HL,$9B0E
    OR (HL)
    RET NZ
    CALL ENTRY_WARNING_VALID
    RET NC
    JP $026F
    DEFS $0060-$,$FF
    DB $FF,$FF,$FF,$FF,$FF,$FF ; Preserve native05C9 XOR input0060-0065.

; JP0103. Per-frame register save, sprite-buffer handshake, input capture and mode dispatch.
VBLANK_NMI:
    JP 0x0103 ; $0066 | C30301
    DB $31,$00,$A0,$21,$80,$C1,$06,$08,$36,$00,$23,$10,$FB,$32,$00,$C0 ; $0069
    DB $06,$00,$21,$00,$00,$AF,$86,$23,$10,$FC,$D6,$00,$C3,$88,$00,$C3 ; $0079
    DB $DC,$57,$CD,$38,$5C,$3A,$91,$09,$32,$80,$C1,$32,$00,$C0,$C3,$F7 ; $0089
    DB $05,$21,$20,$84,$0E,$0E,$11,$20,$00,$19,$06,$10,$CD,$B0,$00,$23 ; $0099
    DB $23,$10,$F9,$0D,$20,$F0,$C9,$E5,$36,$AF,$23,$36,$4F,$11,$1F,$00 ; $00A9
    DB $19,$36,$05,$23,$36,$86,$E1,$C9,$52,$4A,$40,$0A,$18,$4A,$00,$06 ; $00B9
    DB $E0,$35,$D0,$15,$C0,$05,$A0,$31,$B0,$0A,$FF,$D0,$20,$E0,$0C,$F0 ; $00C9
    DB $08,$00,$10,$20,$0C,$00,$10,$F0,$02,$E0,$02,$D0,$02,$C0,$06,$B0 ; $00D9
    DB $02,$A0,$02,$90,$02,$80,$08,$70,$02,$60,$02,$50,$02,$40,$0C,$FF ; $00E9
    DB $21,$3B,$86,$7E,$D6,$EE,$C0,$C3,$0B,$08 ; $00F9

; 0111 toggles A700 parity; A701/A702 serialize copy0244 with Konami-1. Preserve ordering and frame timing.
MAIN_NMI_HANDLER:
    DB $F5,$C5,$D5,$E5,$08,$D9,$F5,$C5,$D5,$E5,$DD,$E5,$FD,$E5,$21,$00 ; $0103
    DB $A7,$7E,$3C,$E6,$01,$77 ; $0113
    ; Hold the video CPU until the ship is ready. Keep the borrowed
    ; arrival count 32 at 011B and formation turn step 02 at 0120.
    LD A,0
    LD ($A701),A
    XOR A
    LD ($A702),A
    ASSERT $ == $0122
    LD ($C000),A
    LD A,($9662)
    AND A
    JR Z,NOVA_SET_SIDE
    LD A,($9442)
    AND A
    JR Z,NOVA_FLIP_SIDE
    XOR A
    JR NOVA_SET_SIDE
NOVA_FLIP_SIDE:
    INC A
NOVA_SET_SIDE:
    ; Keep operand 07 at 0136. The enemy fire sound at 5CAC reads it.
    ASSERT $ == $0135
    LD ($9407),A
    LD ($C185),A
CAPTURE_PHYSICAL_INPUTS:
    ; C000, C080, C0A0, C0C0, C0E0 -> 942D..9431
    LD HL,$C000
    LD DE,$942D
    LD BC,$0580
NOVA_SAMPLE_PORT:
    LD A,(HL)
    CPL
    LD (DE),A
    INC E
    LD L,C
    LD A,C
    ADD A,$20
    LD C,A
    DJNZ NOVA_SAMPLE_PORT
    CALL NOVA_STAGE_PLAYER
    INC A ; Preserve carry and test live state FF.
    LD E,0
    CALL C,$2563 ; Preserve carry for fire, Z selects a live ship.
    ; Every path releases A701. An accepted fire edge can include a
    ; launch request before the normal advance and next-bank copy.
    CALL $1F30
    CALL $0244
    ; Z80 writes L first. Clear busy before setting ready, as before.
    LD HL,$0100
    LD ($A701),HL
    XOR A
    LD ($C180),A
    JR NOVA_FRAME_TICK
    ASSERT $ == $016A
SHOT_DISPLAY_RADIUS:
    LD A,(HL)
    RET NZ
    RRA ; Carry is clear after CP 8 on a player shot.
    ADD A,29
    RET
    DB $90,$0A ; Preserve sum 0071..0170 and XOR 0100..01FF.
NOVA_FRAME_TICK:
    ASSERT $ == $0172
    DB $21,$00,$94,$34,$21,$4E,$94,$7E,$3C,$27,$77,$CD,$BC ; $016F
    DB $10,$21,$92,$01,$E5,$3A,$2B,$94,$E6,$03,$F7 ; $017F

; Four inline words indexed by942B&3, consumed by RST30 at0189; continuation0192 was pushed explicitly.
MAIN_MODE_POINTERS:
    DB $FE,$0E,$24,$0F,$1F,$10,$28,$08,$CD,$1F,$5C,$FD,$E1,$DD,$E1,$E1 ; $018A
    DB $D1,$C1,$F1,$D9,$08,$E1,$D1,$C1,$3E,$01,$32,$80,$C1,$F1,$C9,$20 ; $019A
    DB $28,$00,$11,$10,$11,$FE,$50,$28,$70,$14,$80,$11,$60,$05,$40,$0F ; $01AA
    DB $FF,$21,$00,$84,$22,$09,$94,$3E,$20,$32,$08,$94,$06,$00,$21,$A8 ; $01BA
; Copyright text sum37A8..38A7 is now9F. Native glyph aliases preserve all pixels.
; 9F/BE expected operands preserve startup XOR0100..01FF=A9 (9F XOR BE =3F XOR1E).
; Keep native SUB/JP NZ and both loops unchanged; no checksum bypass or added storage.
    DB $37,$AF,$86,$23,$10,$FC,$D6,$9F,$C2,$00,$00,$C9,$21,$04,$84,$22 ; $01CA
    DB $09,$94,$3E,$1B,$32,$08,$94,$06,$F0,$21,$00,$39,$AF,$86,$23,$10 ; $01DA
; Sum3900..39EF is nowBE after the displayed-name operands and discarded ADD at3930.
    DB $FC,$D6,$BE,$C2,$AB,$0F,$C9,$11,$87,$0E,$B1,$47,$0F,$83,$B1,$6D ; $01EA
    DB $83,$39,$2A,$B1,$83,$FA,$8B,$EE,$A7,$0F,$6D,$37,$9E,$2A,$09,$94 ; $01FA
    DB $06,$20,$11,$20,$00,$36,$83,$CB,$94,$36,$00,$CB,$D4,$19,$10,$F5 ; $020A
    DB $2A,$09,$94,$23,$22,$09,$94,$21,$08,$94,$35,$C9,$60,$45,$40,$0A ; $021A
    DB $F0,$31,$20,$12,$50,$0A,$70,$15,$90,$1A,$A0,$1A,$FF,$63,$42,$80 ; $022A
    DB $AA,$80,$25,$70,$15,$90,$15,$A0,$0A,$FF ; $023A

; Source9800 goes to A000/A200 selected by A700. Main9000 objects are separate from9800 output bytes.
COPY_SPRITE_OUTPUT_SHADOW:
    LD A,($A700)
    ADD A,A
    OR $A0
    LD D,A
    LD HL,$9800
    LD E,L
    ; Reuse the existing 16-LDI burst for the 240-byte prefix.
    LD BC,240
    CALL $20F1
    JP $0433
    ASSERT $ == $0258
POINT_BLANK_CHECK:
    ; Only reached after both ship contact coordinates match. Retest
    ; volleys before committing the ram. Keep the body scan registers.
    PUSH BC
    PUSH DE
    PUSH HL
    CALL $59D7
    POP HL
    POP DE
    POP BC
    RET
    DEFS $0263-$,0
    ASSERT $ == $0263
SHOT_DISPLAY_OWNER:
    ; The pickup uses palette 0D, death fragments use a different
    ; palette. Only player shot 08 (plus flip bits) gets the muzzle offset.
    INC L
    INC L
    LD A,(HL)
    DEC L
    DEC L
    AND $3F
    CP 8
    JP SHOT_DISPLAY_RADIUS
    ASSERT $ == $026F
ENTRY_QUEUE_BATCH:
    LD A,($960D)
    CP 4
    RET NC
    JP ENTRY_QUEUE_LOOKUP
    DEFS $027B-$,$00
ENTRY_BIN_FINISH:
    LD ($9B00),A
    JR ENTRY_PRECOMPUTE_TRANSFORM
    DEFS $0280-$,$00
    ASSERT $ == $0280
; NMI tail hook: no sprite allocation or collision objects. Preserve native sound drain.
ENTRY_WARNING_TICK:
ENTRY_WARNING_UPDATE:
    LD A,($9B03)
    AND A
    JP Z,$56E1 ; Idle frames use the native-cost direct sound tail.
    LD B,A
    CALL ENTRY_WARNING_VALID
    JP NC,$56DE
ENTRY_WARNING_LIVE:
    ; All symbols and arrows share one gold pulse, independent of aim and fire.
    LD A,($9400)
    AND 8
    LD C,$21
    JR NZ,ENTRY_WARNING_CELLS
    LD C,$2F
ENTRY_WARNING_CELLS:
    ASSERT $ == $0299 ; $56EF enters here with C=0 to restore the background.
    LD HL,$9B10
ENTRY_WARNING_CELL:
    LD E,(HL)
    INC L
    LD D,(HL)
    INC L
    LD A,(DE)
    INC L
    INC L
    CP (HL)
    DEC HL ; Preserve comparison while returning to the saved tile.
    DEC HL
    JR Z,ENTRY_WARNING_TILE_SAVED
    LD (HL),A
ENTRY_WARNING_TILE_SAVED:
    LD A,C
    AND A
    LD A,(HL)
    INC HL
    INC HL
    JR Z,ENTRY_WARNING_WRITE_TILE
    LD A,(HL)
ENTRY_WARNING_WRITE_TILE:
    LD (DE),A
    RES 2,D
    DEC L
    LD A,(DE)
    CP $21
    JR Z,ENTRY_WARNING_OWNED
    CP $2F
    JR Z,ENTRY_WARNING_OWNED
    LD (HL),A ; Retain a newer native color under the cue.
ENTRY_WARNING_OWNED:
    LD A,C
    AND A
    JR NZ,ENTRY_WARNING_WRITE_COLOR
    LD A,(HL)
ENTRY_WARNING_WRITE_COLOR:
    LD (DE),A
    INC L
    INC L
    DJNZ ENTRY_WARNING_CELL
    LD A,C
    AND A
    JP NZ,$56E1
    LD ($9B03),A
ENTRY_WARNING_DONE:
    RET
; Queue selection still samples RNG in the same NMI. The foreground
; forecast expands the immutable ROM descriptor and publishes the RAM
; pointer with a single word store. An immediate release without a forecast
; takes this same cold path, never waiting for a foreground tick.
ENTRY_RESOLVE_BATCH:
    ASSERT $ == $02D2
    LD HL,($9B0C)
    BIT 7,H
    RET NZ ; Already expanded (or an explicit RAM route).
    CALL $5676 ; UNPACK_BATCH
    INC HL
    LD ($9B0C),HL
    RET
    ASSERT $ == $02E0
ENTRY_SECONDARY_SETUP_RETURN:
    LD IX,$9010
    RET
    ASSERT $ == $02E5
; Shared eligibility also cancels an unpublished cue on death/mode changes.
ENTRY_WARNING_VALID:
    LD A,($942B)
    XOR 3 ; Unlike CP, rejected modes always return carry clear.
    RET NZ
    LD A,($9000)
    INC A
    RET NZ
    JP ENTRY_VALID_STATE
    DEFS $02F4-$,$00
; Compose wave reflection, cocktail side and random group orientation once.
ENTRY_PRECOMPUTE_TRANSFORM:
    LD HL,$4F6F ; Guarded native zero, used only as an angle input.
    CALL $4F48
    LD E,A
    LD A,C
    CP 2
    SBC A,A
    AND $80
    LD D,A
    LD A,($9B01)
    XOR D
    LD ($9B07),A
ENTRY_COMPOSE_FORWARD:
    LD A,($9B00)
    ADD A,E ; Native zero plus cocktail/reflection is0 or128: negation is identical.
    LD ($9B06),A
    RET
    ASSERT $ <= $0320
    DEFS $0312-$,$00
ENTRY_VALID_STATE:
    LD A,($942C)
    CP 15
    JR C,ENTRY_STATE_LOW
    SUB 10
ENTRY_STATE_LOW:
    SUB 5
    CP 3 ; Carry means regular caption/count-in/play or chance banner/count-in/play.
    RET
    ASSERT $ == $0320
ENTRY_SETUP_BATCH:
    LD A,($9B02)
    AND A
    CALL Z,ENTRY_PREPARE_BATCH
    JP $4FA8
ENTRY_PREPARE_BATCH:
    LD A,($960B)
    LD D,A ; Ordered picker returns the phase. Random picker returns a table cursor.
    AND $FC
    LD E,A
    LD A,($960D)
    DEC A
    ADD A,E
    LD E,A
    LD A,($91AE)
    AND A
    LD A,E
    JR Z,ENTRY_PICK_CATALOG
    ADD A,24
ENTRY_PICK_CATALOG:
    CALL TUNE_PICK_FORMATION
    PUSH HL
    CALL $1381
    RRCA ; C bit7 = independent direction, bits0..1 select a safe start.
    LD C,A
    LD A,($9B2F)
ENTRY_CATALOG_INDEX:
    LD E,A
    SRL A
    RES 0,A
    ADC A,0 ; Compress duplicate profile pairs: original IDs i and i^2 match.
    CALL $5666 ; Select the calibrated bearing for this movement preset.
    LD ($9B04),A
    LD A,E
    LD HL,$574E
    RST $08
    CALL $422B ; B = layout, C = screened sample, A bit7 = direction.
    AND $80
    LD ($9B01),A
    LD A,B
    LD ($9B05),A
    LD A,C
    RLCA
    CALL $5318 ; Commit one rotation shared by the preview and release.
    CALL $335D ; Reset this queued preview's single lifetime.
    CALL ENTRY_COMPOSE_ALIAS
    POP HL
    LD ($9B0C),HL ; Save the descriptor for forecast or immediate release.
    NOP
    LD A,1
    LD ($9B0E),A
ENTRY_PREPARE_DONE:
    RET
ENTRY_COMPOSE_ALIAS:
    LD HL,$9B07
    LD A,($9B05)
    LD B,A
    AND $E0 ; All storage offsets are multiples of 32. Bit4 is CCW policy.
    BIT 7,(HL)
    JR Z,ENTRY_ALIAS_OFFSET
    NEG
ENTRY_ALIAS_OFFSET:
    DEC L
    ADD A,(HL)
    LD (HL),A
    INC L
    LD A,B
    AND 8
    RLCA
    RLCA
    RLCA
    RLCA
    XOR (HL)
    LD (HL),A
    RET
    ASSERT $ == $039D
    INCLUDE "../warnings/bonus-starts.asm"
    ASSERT $ == $03A5
ENTRY_OVERLAPPING_ORIGINS:
    LD DE,($9B10)
    OR A
    SBC HL,DE
    LD DE,32
    ADD HL,DE
    LD A,H
    AND $3F ; Ignore the pending arrow-side flags on both streams.
    RET NZ
    LD A,L
    AND $9F ; Stagger coincident or adjacent pairs, including one guard column.
    RET
    ASSERT $ <= $03B8
    DEFS $03B8-$,$00
ENTRY_RENDER_READY:
    LD IX,$9B10
    LD HL,($9B04) ; L = queued bearing/slot, H = queued layout.
    LD A,H
    AND 2
    ADD A,2
    LD B,A
    LD ($9B03),A
    LD A,H
    AND 4 ; Upper four slots use the existing layout variant bit.
    LD H,A
    CALL $54B3
    LD HL,ENTRY_REGULAR_ICONS
    RST $08
    LD C,A
ENTRY_RENDER_STREAM:
    LD L,(IX+0)
    LD H,(IX+1)
    LD A,C
    CALL $52B4 ; ENTRY_SAVE_LEFT strips the side flag and saves the left tile.
    EX DE,HL
    RST $20
    EX DE,HL
    LD A,(IX+4)
    CALL $53D9
    DEC B
    DJNZ ENTRY_RENDER_STREAM
    LD A,2 ; Published, including after artwork expiry. Never queue/reroll it again.
    LD ($9B0E),A
    JP $1F06 ; Arm the bounded lifetime at the first draw, never beforehand.
    ASSERT $ == $03F2
ENTRY_VECTOR_STORE:
    LD (IX+4),A
    JP $0454
; Packed measured bearing offsets and indicator slots (generated from source).
ENTRY_WARNING_GLYPH_MAP:
    DB $10,$10,$A1,$A1,$9B,$63,$CA,$3A,$2C,$2C,$85,$9D,$64,$A5,$A6,$A7
    DB $E0,$99,$8A,$5B,$A4,$A5,$9E,$9F
    ASSERT $ == $0410
ENTRY_QUEUE_POINTER:
    CALL $51D2 ; Forecast and actual release select the same folded pointer row.
    AND $1F
    ADD A,A
    ADD A,A
    ADD A,B
    LD HL,$5152
    RST $10
    EX DE,HL
    CALL ENTRY_PREPARE_BATCH
    POP HL ; Paired with ENTRY_QUEUE_LOOKUP in the NMI-only dispatcher.
    DEC (HL) ; Restore960D before any native consumer can run.
    LD A,$80
    LD ($9B02),A
    RET
    ASSERT $ == $0428
ENTRY_SECONDARY_WAVE:
    LD ($9B06),A
    LD A,C
    CP 2
    SBC A,A
    AND $80
    JR ENTRY_SECONDARY_WAVE_END
    DEFS $0433-$,$00
    INC D
    LD E,C ; The 240-byte burst returned BC=0.
    LD HL,$9900
    ; Only this output copy eases radii 45,50 to 51,54. Logical
    ; positions and collisions use the original 40,45,50,55 sequence.
ENTRY_COPY_SHOTS:
    LD A,(HL)
    CP 45
    JR C,SHOT_DISPLAY_STORE
    CP 55
    CALL C,SHOT_DISPLAY_OWNER
SHOT_DISPLAY_STORE:
    LD (DE),A
    INC E
    INC L
    LDI
    LDI
    LDI
    LD A,L
    CP 24
    JR NZ,ENTRY_COPY_SHOTS
    INC B ; 18 LDIs from zero left B=$FF.
    JP SHOT_COPY_TAIL
    ASSERT $ == $0454
ENTRY_ROTATE_ANGLE:
    LD A,($9B07)
    AND A
    LD A,($9B06)
    JR Z,ENTRY_ANGLE_FORWARD
    SUB (HL)
    RET
ENTRY_ANGLE_FORWARD:
    ADD A,(HL)
    RET
; Native appearances remove their own preview; the next group's clock is separate.
ENTRY_APPEARANCE_CLOCK:
    JP $1EE5
ENTRY_RELEASE_COUNT:
    LD ($91FE),A ; Native formation-clear count, including survival's six actors.
    LD ($9E98),A ; Appearance count is independent of kills and parked survivors.
    RET
ENTRY_BONUS_LAYOUT:
    RES 0,B ; Remove the lookup offset. These are paired outer streams.
    RES 2,B
    LD A,C
    RET
    ASSERT $ == $0471
ENTRY_WARNING_COLD:
    JP $048F
    DEFS $0474-$,$00
ENTRY_REVERSE_ROUTE:
    LD B,(HL)
    LD A,($9B07)
    XOR B
    RET
    ASSERT $ == $047A
ENTRY_SECONDARY_FLAGS:
    LD A,($9477)
    INC A
    AND $FC
    LD E,A
    LD A,B
    RRCA
    RRCA
    AND 3
    ADD A,E
    LD HL,$574E
    RST $08
    RET
    DEFS $048C-$,$00
ENTRY_WARNING_DELAY:
    JP $0BE9 ; Independent member spacing; the group warning window lives at1EF3.
ENTRY_WARNING_COLD_STATE:
    ; Cold57DC calls this before301B clears9Bxx. Do not read uninitialized tiles.
    PUSH AF
    XOR A
    LD ($9B02),A
    LD ($9B03),A
    LD ($9B0E),A
    POP AF
    LD ($C000),A
    RET
    ASSERT $ == $049F
ENTRY_SECONDARY_WAVE_END:
    LD ($9B07),A
    CALL ENTRY_COMPOSE_ALIAS
    POP HL ; Descriptor saved at $5399.
    JP ENTRY_SECONDARY_SETUP_RETURN
    ASSERT $ == $04A9
    LDI ; 33rd contiguous byte, just before the strided suffix.
    ; Seven two-byte copies at stride four, then the original final
    ; byte and expanded pool tail. LDI still accounts for every byte in BC.
    LD A,7
NOVA_COPY_PAIR:
    INC L
    INC L
    INC E
    INC E
    LDI
    LDI
    DEC A
    JR NZ,NOVA_COPY_PAIR
    INC L
    INC L
    INC E
    INC E
    JR $04E7
NOVA_STAGE_PLAYER:
    ; Same mode mask and state numbers as 0184 and 0830. State 5
    ; retains the arrival gate. No controls during results or transitions.
    LD HL,($942B)
    INC L
    LD A,L
    AND 3 ; Only mode 3 wraps to zero. Clear carry on non-game returns.
    RET NZ
    LD A,H
    CP 17
    JR Z,NOVA_PLAYER_PAIR
    SUB 5
    CP 3
    RET NC
    OR A
    JR NZ,NOVA_PLAYER_PAIR
    CALL $122C
    AND A
    RET NZ
NOVA_PLAYER_PAIR:
    CALL $1857
    LD A,($A700)
    ADD A,A
    XOR $A2 ; Opposite bank. The display list references this page.
    LD D,A
    LD A,($9000)
    SCF ; A player update ran.
    RET
    DEFS $04E7-$,0
    DB $C3,$BB,$9A ; $04E7 CAP_COPY

; Optional diagnostic signature55 at6000; sum0F10..100F must equalB3; failure JP NZ3785 remains intact.
NATIVE_STARTUP:
    LD SP,0x9800 ; $04EA | 310098
    LD (0xc000),A ; $04ED | 3200C0
    LD HL,0xc180 ; $04F0 | 2180C1
    LD B,0x8 ; $04F3 | 0608
    LD (HL),0x0 ; $04F5 | 3600
    INC HL ; $04F7 | 23
    DJNZ 0x04f5 ; $04F8 | 10FB
    LD A,(0x6000) ; $04FA | 3A0060
    CP 0x55 ; $04FD | FE55
    JP Z,0x6000 ; $04FF | CA0060
    XOR A ; $0502 | AF
    LD (0xc000),A ; $0503 | 3200C0
    LD B,A ; $0506 | 47
    LD HL,0xf10 ; $0507 | 21100F
    ADD A,(HL) ; $050A | 86
    INC HL ; $050B | 23
    DJNZ 0x050a ; $050C | 10FC
    SUB 0xb3 ; $050E | D6B3
    LD (0xc000),A ; $0510 | 3200C0
    JP NZ,0x3785 ; $0513 | C28537
    JP 0x0069 ; $0516 | C36900
    DB $D0,$20,$E0,$0C,$F0,$08,$00,$10,$20,$04,$FE,$AF,$87,$01,$FA,$6D ; $0519
    DB $B1,$9D,$6D,$EE,$3A,$0F,$01,$83,$B5,$A7,$83,$39,$B1,$37,$7F,$48 ; $0529
    DB $B1,$83,$EE,$6D,$48,$3A,$EE,$83,$E0,$73,$83,$C0,$83,$8F,$17,$9E ; $0539
    DB $5A,$50,$80,$2D,$60,$05,$40,$05,$20,$05,$DA,$1A,$00,$22,$DA,$15 ; $0549
    DB $D0,$0D,$FF,$CD,$07,$02,$C0,$3A,$43,$39,$32,$2C,$94,$3A,$AD,$09 ; $0559
    DB $32,$2B,$94,$32,$FF,$A7,$06,$80,$21,$78,$37,$97,$AE,$23,$10,$FC ; $0569
; Original attract check056F: XOR3778..37F7=F0 plus057A=10 returns00.
; Preserve native round-end sum and title-block XOR. Idle05F4 alone redirects
; to53A1 (same target-byte XOR);1B81 compensates its affected attract sum.
    DB $C6,$10,$C2,$45,$18,$C9,$21,$A0,$40,$06,$00,$3E,$00,$86,$23,$10 ; $0579
    DB $FC,$C6,$E5,$C2,$76,$48,$11,$98,$33,$21,$44,$84,$0E,$1C,$06,$07 ; $0589
    DB $1A,$77,$CB,$94,$36,$25,$CB,$D4,$2C,$13,$10,$F4,$D5,$11,$19,$00 ; $0599
    DB $19,$D1,$0D,$20,$E9,$C9,$21,$44,$84,$11,$19,$00,$0E,$1C,$06,$07 ; $05A9
    DB $36,$83,$CB,$94,$36,$20,$CB,$D4,$2C,$10,$F5,$19,$20,$F0,$06,$00 ; $05B9
    DB $21,$60,$00,$AF,$AE,$23,$10,$FC,$D6,$00,$00,$00,$00,$C9,$21,$00 ; $05C9
    DB $A0,$11,$01,$A0,$01,$FF,$07,$36,$00,$ED,$B0,$32,$00,$C0,$C3,$04 ; $05D9
    DB $4A,$47,$0F,$0F,$0F,$0F,$E6,$0F,$C3,$08,$17,$C3,$A1,$53,$3A,$65 ; $05E9
    DB $58,$67,$3A,$33,$94,$6F,$7E,$07,$DA,$F4,$05,$4E,$36,$FF,$23,$46 ; $05F9
    DB $36,$FF,$23,$7D,$E6,$3F,$32,$33,$94,$79,$E6,$0F,$21,$20,$06,$D7 ; $0609
    DB $78,$21,$F4,$05,$E5,$EB,$E9,$AF,$1F,$E4,$07,$7B,$24,$1C,$38,$85 ; $0619
    DB $06,$27,$4E,$EE,$42,$7F,$05,$AF,$05,$D0,$20,$E0,$0C,$F0,$04,$00 ; $0629
    DB $0E,$10,$02,$20,$02,$30,$02,$40,$02,$50,$02,$60,$02,$70,$02,$80 ; $0639
    DB $02,$90,$02,$A0,$02,$B0,$02,$C0,$02,$D0,$02,$E0,$02,$F0,$0C,$00 ; $0649
    DB $0C,$10,$01,$20,$01,$30,$01,$40,$08,$FF,$60,$12,$50,$08,$40,$02 ; $0659
    DB $30,$02,$20,$02,$FE,$21,$65,$94,$36,$06,$01,$00,$00,$10,$FE,$32 ; $0669
    DB $00,$C0,$0D,$20,$F8,$35,$20,$F2,$AF,$C3,$8B,$00 ; $0679
    INCLUDE "../scoring/score-apply.asm"
    DB $CD,$07,$02,$C0,$21,$E0,$11,$06,$00,$AF,$AE ; $06DE
    DB $23,$10,$FC,$D6,$06,$C2,$FE,$42,$16,$07,$FF,$C3,$0B,$08,$3A,$58 ; $06E9
    DB $94,$A7,$20,$1C,$3A,$22,$30,$CD,$E4,$07,$CD,$55,$07,$3A,$6F,$00 ; $06F9
; Native0711 borrowed blank83 from37AC; C now owns that copyright cell.
; Read unchanged83 at2AB9 instead. Address bytes B9+2A equal AC+37 modulo256,
; so the original LD A,(nn),13T timing and full-program sum remain unchanged.
    DB $CD,$1C,$38,$11 ; $0709
    DB $21,$85,$06,$08 ; $070D
    DB $3A,$B9,$2A,$12,$E7,$10,$F9,$C9 ; $0711
    DB $3A,$D4,$06,$CD,$E4,$07,$CD,$55,$07,$3A,$00,$12,$CD,$E4,$07,$CD ; $0719
    DB $5F,$07,$C9,$60,$12,$50,$08,$40,$02,$30,$01,$20,$01,$10,$01,$00 ; $0729
    DB $01,$F0,$01,$E0,$01,$D0,$01,$C0,$01,$B0,$01,$C0,$02,$B0,$01,$A0 ; $0739
    DB $01,$80,$08,$70,$01,$60,$01,$50,$01,$40,$01,$FF ; $0749
    INCLUDE "../scoring/score-display.asm"
    DB $7E,$0F,$0F,$0F,$0F,$CD,$8E,$07,$E7,$7E ; $077F
    DB $CD,$8E,$07,$E7,$C9,$E6,$0F,$E5,$21,$62,$33,$CF,$E1,$12,$CB,$92 ; $0789
    DB $79,$12,$CB,$D2,$C9 ; $0799
    INCLUDE "../scoring/score-digits.asm"
; Both planet caption IDs share one name record. Draw the prefix first,
; continuing from its final tile with the same color and native glyph loop.
    ASSERT $ == $07E4
    CALL CAPTION_RECORD
    JR NC,$07EF
    PUSH HL
    CALL $318D ; CAPTION_PREFIX
    POP HL
    NOP
    ASSERT $ == $07EF
    DB $7E,$FE,$9E,$C8,$12,$CB,$92,$79,$12,$CB
    DB $D2,$23,$E7,$C3,$EF,$07,$21,$2B,$94,$34,$AF,$32,$2C,$94,$CD,$00 ; $07F9
    DB $14,$C9,$21,$2C,$94,$34,$C9
    ASSERT $ == $0810
    ; LIFE EVERY 50000 PTS
    DB $16,$87,$05,$8B,$48,$93,$0F,$83,$0F,$AE,$0F,$6D,$A7,$83,$76,$6E,$6E,$6E,$6E,$83,$FA,$39,$37,$9E
    DB $21
    ASSERT $ == $0829
    DB $7C,$4B,$E5,$3A,$2C,$94,$F7 ; $0829

; Initial24 gameplay-state targets seeded for analysis. Later bytes are not assumed executable or free capacity.
GAME_SUBSTATE_POINTERS:
    DB $4D,$5F,$E0,$45,$E9,$37,$CE,$1F,$65,$38,$5B,$25,$10,$2E,$B3,$08 ; $0830
    DB $55,$42,$54,$4C,$1A,$0A,$BD,$13,$42,$0B,$71,$0B ; $0840
    DW NOVA_PLANET_APPROACH_WAIT
    DB $B9,$0B
    DW $0BE7,$0C04,$0C98,$3B91,$404E,$0D97,$4050,$1580 ; State 19 END_TICK
    DB $70,$04,$60,$04,$50,$04,$40,$04,$30,$04,$20,$04,$10,$04,$00,$04 ; $0860
    DB $F0,$04,$E0,$04,$D0,$04,$C0,$04,$B0,$04,$A0,$04,$90,$04,$80,$30 ; $0870
    DB $90,$05,$C0,$05,$E0,$05,$00,$3C,$F0,$15,$E0,$0A,$FF,$14,$87,$01 ; $0880 | 1 WARP TO
    DB $17,$83,$2A,$EE,$6D,$FA,$83,$39,$B1,$9E ; $0890
; The absolute stage and the 24-stage cycle share the same low two
; bits. Only a player's first stage gets the $25 lead-in to $26.
; Later Neptune loops and all resumes use the ordinary phase table.
NOVA_WAVE_START_MUSIC:
    LD A,($9609) ; $089A
    AND A
    JP Z,$5DB6
NOVA_WAVE_MUSIC_PHASE:
    NOP ; $08A1 | raw phase already indexes the native four-handler table.
    AND $03
    RST $30
    DW $5DBC,$5DC2,$5DC8,$5DB6
NOVA_WAVE_RESUME_MUSIC:
    LD A,($960B) ; $08AD
    JP NOVA_WAVE_MUSIC_PHASE

; Calls player1857, firing1F30, attack release324B, projectile/object work2190/22F3 and special object handlers4516/4816.
ACTIVE_GAME_UPDATE:
    DB $CD,$B0,$9E,$CD,$A1,$0E,$CD,$0E,$59,$CD,$86,$16,$18,$04,$00,$00 ; $08B3 (skip former player pair)
    DB $00,$00,$CD,$00,$9A,$CD,$90,$21,$CD,$F3,$22,$CD,$16,$45,$CD,$16 ; $08C3
    DB $48,$CD,$17,$16,$CD,$03,$22,$3A,$00,$90,$3C,$CA,$A6,$09,$3D,$C0 ; $08D3
    DB $3A,$69,$96,$A7,$CA,$75,$0D,$CD,$8F,$9B,$C0 ; $08E3
    JR $08F8 ; Skip helper after the existing private death barrier.
    ASSERT $ == $08F0
; State 1 always enters 26CF. Its first instructions load the ship and
; route fields, with no inputs from RST30's table-index registers.
    CP 1
    JP Z,$26CF
    JP $2540 ; Every other FF behavior retains the native dispatch.
    ASSERT $ == $08F8
    DB $CD,$D2,$09,$3A,$58,$94,$A7,$28,$03,$CD,$43 ; $08F8
    DB $0E,$11,$05,$01,$FF,$3A,$58,$94,$A7,$28,$02,$1C,$FF,$AF ; $0903
; Death: clear native power-up and the per-life spinner appearance count.
    CALL $4AD2
    DB $32,$FD,$A7 ; $0914
    CALL $5A4A ; Clear native919E and the regular streak. Preserve the long-game flag.
; 5A4A returns from 2AA7 with HL=961E. The adjacent byte belongs to
; this player's stage and is cleared at 0E11. Ignore formation state 4.
; Shift the previous death flag into bit 6 and set bit 7 on every loss.
    ASSERT $ == $091A
    DEC L
    LD A,(HL)
    AND $80
    SCF
    CALL MARK_STAGE_DEATH ; Also debits the life and returns Z for game over.
    PUSH AF ; $0922 preserves the result of the life debit.
    CALL $56EF ; Restore any still-owned warning cells before losing their addresses.
    LD BC,47
    CALL $14C7 ; Discard preview, transform, queued batch and catalog, not scores.
    LD A,($9662)
    AND A
    LD DE,$9620
    JR Z,SAVE_TURN
    LD E,$40
SAVE_TURN:
    LD HL,$9600
    LD C,32 ; The reset's LDIR leaves B=0.
    LDIR
    POP AF
    JR Z,$0989
    ; DE ends at 9640 for P1 or 9660 for P2. Check the other save.
    BIT 5,E
    JR Z,CHECK_OTHER_TURN
    LD E,$20
CHECK_OTHER_TURN:
    LD A,(DE)
    AND A
    JR Z,$0953
    LD HL,$9662
    LD A,(HL)
    XOR 1
    LD (HL),A
    DEFS $0953-$,0
    ASSERT $ == $0953
    DB $3E,$5A,$32,$65,$94,$3A,$67,$00,$32,$2C,$94,$C9,$38,$2A,$50,$05 ; $0953
    DB $60,$05,$70,$05,$80,$05,$A0,$0A,$80,$15,$60,$1A,$70,$05,$90,$05 ; $0963
    DB $C0,$05,$D0,$05,$D0,$05,$E8,$05,$F8,$15,$E0,$0A,$FF,$CD,$00,$14 ; $0973
    DB $32,$00,$C0,$C3,$C3,$52 ; $0983
    ASSERT $ == $0989
    LD DE,$0109
    LD A,($9662)
    AND A
    JR Z,GAME_OVER_PLAYER ; Displacement $01 at $0991 enables NMI at $008E.
    INC E
GAME_OVER_PLAYER:
    RST $38 ; Preserves DE and BC. BC is still zero from SAVE_TURN's LDIR.
    LD E,$0B
    RST $38
    CALL $20E0 ; Stop combat audio and arm the continue offer.
    LD ($9465),A ; Native attract-mode timeout.
    ASSERT $ == $099D
    CALL $3AF2
    CALL $3C5C ; Clear live objects and request the time display.
    DB $C3,$0B,$08 ; $09A3

; Pending orbs count as unfinished wave work; normal active-count/other gates remain.
    LD A,(0x9400) ; $09A6
    AND 0xf ; $09A9
    RET Z ; $09AB
    LD A,(0x9601) ; $09AC
    AND A ; $09AF
    RET NZ ; $09B0
    CALL $2321 ; $09B1 | actual population OR pending orb request
    AND A ; $09B4
    RET NZ ; $09B5
    LD A,(0x92f0) ; $09B6
    AND A ; $09B9
    RET NZ ; $09BA
    LD A,($9E20) ; $09BB | Dedicated asteroid still blocks wave completion.
    AND A ; $09BE
    RET NZ ; $09BF
    LD A,(0x92be) ; $09C0
    AND A ; $09C3
    RET NZ ; $09C4
    LD HL,0x918e ; $09C5
    DEC (HL) ; $09C8
    RET NZ ; $09C9
    CALL $50D9 ; Survival completion; native960C=FF remains.
    NOP
    JP 0x0dba ; $09CE
    DB $C9 ; $09D1
    ASSERT $ == $09D2
; Death still inspects all 36 states. Keep borrowed values 09D6=1,
; 09E7=36, 09F8=6, 09F9=24h and the 0B50 integrity words at 0A10.
SAVE_PARKED:
    JR PARKED_SAVE_GENERAL
PARKED_SAVE_DEST:
    LD DE,$0110 ; 09D6=1 is also the attract life count.
    LD A,D
    DEC D ; DE=16, A=player mask.

    LD HL,$9662
    AND (HL)
    ADD A,$B5
    LD L,A
    LD H,$90
    RET
    ASSERT $ == $09E3
; Only 0DC4 enters here. 0E43 just cleared all 36 activity bytes.
; Save zeros for this player. No live records or effects remain.
SAVE_EMPTY_PARKED:
    CALL PARKED_SAVE_DEST
    LD B,36
    XOR A
PARKED_SAVE_ZERO:
    LD (HL),A
    ADD HL,DE
    DJNZ PARKED_SAVE_ZERO
    RET
PARKED_SAVE_GENERAL:
    LD HL,$90B0
    LD DE,16
    EXX
    CALL PARKED_SAVE_DEST
    LD B,36
    ASSERT $ == $09FA
    DB $D9,$7E,$3C,$20,$07,$D9,$36,$FF,$D9 ; $09FA
    DB $C3,$14,$0A,$3D,$28,$07,$3A,$05,$96,$3D,$32,$05,$96,$D9,$36,$00 ; $0A03
    DB $D9,$19,$D9,$19,$10,$E1,$C9 ; $0A13
    ASSERT $ == $0A1A
    INCLUDE "../continue/initials.asm"
    DB $21,$40,$96,$3A,$20,$96,$B6,$C0,$3A,$40,$94,$A7,$20,$20,$3A,$06 ; $0B03
    DB $94,$FE,$01,$D8,$28,$0D,$3A,$2E,$94,$E6,$18,$C8,$FE,$08,$28,$0B ; $0B13
    DB $C3,$8A,$10,$3A,$2E,$94,$E6,$18,$FE,$08,$C0,$C3,$A0,$10,$3A,$2E ; $0B23
    DB $94,$E6,$18,$C8,$C3,$7B,$0F,$E0,$84,$1D,$8F,$45,$F5,$FA,$9E,$CD ; $0B33
    DB $2D,$3B,$CD,$43,$0E,$AF,$32,$69,$96 ; $0B43
    CALL $5F66 ; Final game exit only, after turn and initials processing.
    DB $AF,$2A,$10,$0A ; $0B4F
    DB $ED,$5B,$12,$0A,$ED,$4B,$14,$0A,$19,$09,$85,$84,$D6,$DA,$C2,$64 ; $0B53
    DB $29,$3A,$68,$00,$32,$2B,$94,$3A,$02,$01,$32,$2C,$94,$C9 ; $0B63

; Keep the planet label synchronized with the double-speed approach.
NOVA_PLANET_APPROACH_INIT:
    CALL 0x3804 ; $0B71
    CALL 0x4b68 ; $0B74
    CALL 0x3af2 ; $0B77
    CALL $4F3F ; $0B7A | Native planet index for the shifted three-wave cycle.
    RRCA ; $0B7D
    RRCA ; $0B7E
    AND 0x7 ; $0B7F
    ADD A,0x20 ; $0B81
    LD E,A ; $0B83
    LD D,0x1 ; $0B84
    RST 0x0038 ; $0B86
    ; With split aim, fold four padding bytes into the seven after WAIT.
    ; Its dispatch pointer above always follows the relocated entry.
    DEFS $0B8C-4*TUNE_SPLIT_AIM-$,0
    CALL 0x5dce
    CALL 0x1b86
    LD A,0xfb
    LD (0x943b),A
NOVA_ADVANCE_PLANET_STATE:
    JP 0x080b
NOVA_PLANET_APPROACH_WAIT:
    CALL $3831
    CALL FAST_TRAVEL
    AND A
    RET NZ
    ; Queue erase and CHARANGE STAGE in the same update, on the terminal tick.
    CALL NOVA_PLANET_CAPTION_ERASE
    JP NOVA_CHANCE_BANNER
    IF TUNE_SPLIT_AIM
    ASSERT $ == TUNE_FORMATION_TABLE
    INCLUDE "../encounter/formation-aim.asm"
    ENDIF
    DEFS $0BAF-$,0
    ASSERT $ == $0BAF
NOVA_CHALLENGE_BREAKDOWN:
    RST $38 ; BONUS at column 8. Queue writes preserve DE and BC.
    LD E,$1E
    RST $38 ; FAILURE at column 0.
    LD E,$1A
    RST $38 ; Native 100 x
    LD A,B
    JR NOVA_CHALLENGE_KILL_COUNT
    DEFS $0BB9-$,$00
    JP NOVA_CHANCE_BANNER_WAIT ; State15: plain120-frame banner after native approach.
    ASSERT $ == $0BBC
    INCLUDE "../progression/entry-rate.asm"
    ASSERT $ == $0BE7
    JR NOVA_ADVANCE_PLANET_STATE ; Follow the shared JP even when split aim moves it.
    ASSERT $ == $0BE9
NOVA_ENTRY_SPACING:
    JP FORMATION_LAUNCH_SPACING
    ASSERT $ == $0BEC
; Retired spacing padding. Caller has already counted this actor exactly once.
SPEED_NATIVE_DISPATCH:
    LD A,(IX+0)
    CP $FE
    RET C ; Inactive/explosion states leave the clock wrapper without AI work.
    INC A
    JP NZ,$252A ; FE startup/orb wait uses its native special dispatch.
    LD A,(IX+10)
    JP $08F0 ; Fast entry case, otherwise the same FF table at 2540.
    DEFS $0BFC-$,0
    ASSERT $ == $0BFC
NOVA_CHALLENGE_UNFINISHED:
    LD HL,$9605
    LD A,($9601)
    OR (HL)
    RET
    DEFS $0C04-$,$00
    ASSERT $ == $0C04
NOVA_CHALLENGE_FRAME:
    CALL $5323 ; Clear parked decorative stars, then animate an adaptive field.
    CALL $1686
    CALL $590E ; Shared collision pass also tests player shots on alternate frames.
    JR $0C13 ; Player and shots already staged before the copy.
    DB $3C,0,0,0 ; Preserve native integrity result.
    CALL $324B
    CALL $22F3
    CALL $1617
    CALL NOVA_CHALLENGE_UNFINISHED
    RET NZ
    JP NOVA_CHALLENGE_RESULTS
    ASSERT $ == $0C23
; Enemy shots are vetoed at2BB3. Retain590E for player-shot collisions.
; Reuse the removed enemy-bullet update for static kill-count drawing.
NOVA_CHALLENGE_KILL_COUNT:
    LD DE,$8652
    JP $05EA
    DEFS $0C2A-$,$00
    ASSERT $ == $0C2A
NOVA_CHALLENGE_RESULTS:
    CALL $0E43
    LD ($91AE),A ; Returns zero, preserving earned-hit917E.
    DEC A
    LD ($9465),A ;255 frames for the complete double-speed results tune.
    LD DE,$0118 ; Partial results queue BONUS after the space in FAILURE BONUS.
    LD C,D ; Native digit palette 1.
    LD A,($917E)
    CP $40
    JR C,NOVA_CHALLENGE_PARTIAL
    CALL BONUS_HEADING ; Queue both rows. B=C=1 for the first payout tier.
    ; The leading digit is also the number of 10,000-point payments.
    CALL $5A93 ; This player's stage, including the post-255 cap.
    CP 24
    JR C,PERFECT_TIER
    INC B
    CP 48
    JR C,PERFECT_TIER
    INC B ; Third trip pays three 10,000-point installments.
PERFECT_TIER:
    LD A,B
    LD ($934E),A
    LD DE,$8692 ; Nine cells, centered below the perfect heading.
    CALL $50DE ; DRAW_PERFECT_TOTAL
    JR NOVA_CHALLENGE_RESULT_TEXT
NOVA_CHALLENGE_PARTIAL:
    LD B,A ; Preserve hit count across text requests.
    CALL NOVA_CHALLENGE_BREAKDOWN
    LD A,B ; $05EA keeps the original two BCD digits in B.
    LD DE,$85B2
    CALL $05EA
    LD DE,$011B ; Partial calculation retains its native 00 PTS suffix.
    RST $38
NOVA_CHALLENGE_RESULT_TEXT:
    DEFS $0C6A-$,0
    CALL $5C88
    JP $5601 ; Play the results tune and advance the state.
    ASSERT $ == $0C70
NOVA_CHANCE_BANNER:
    LD A,$FD
    LD ($943B),A
    CALL REQUEST_BONUS_HEADING
    LD DE,$0114
    RST $38
    CALL $5C9A ; Original FF/05 after the completed planet approach.
    LD A,$FF
    LD ($9000),A
    LD A,($9407)
    RRCA
    AND $80
    ADD A,$40
    LD ($9001),A
    LD HL,$9465
    LD (HL),120
    JP $080B
    ASSERT $ == $0C97
NOVA_CHALLENGE_SUM_BALANCE:
    DB $14 ; Unreachable after JP080B; preserve native sum0BC0..0CBF=31.
    ASSERT $ == $0C98
NOVA_SCORE_MUSIC_ENTRY:
    JP NOVA_SCORE_MUSIC_WAIT
NOVA_PLANET_CAPTION_ERASE:
    LD DE,$0320
    RST $38
    RET
    ASSERT $ == $0CA0
NOVA_CHANCE_BANNER_WAIT:
    CALL $3831
    CALL $1857
    LD HL,$9465
    DEC (HL)
    RET NZ
    LD DE,$0314
    RST $38
    CALL $5C82
    JP $080B
    DEFS $0CB6-$,$00
; Preserve the native credit-prompt flash, its text record and borrowed constants.
;1043/105A call0CB6;380E reads background sprite count0CC2=03.
;Text-pointer40BE references0CDA; preserve the full live text/flash span.
    DB $3A,$00,$94,$47,$E6,$07,$C0,$78,$0F,$0F,$0F,$E6,$03,$21,$F3,$0C ; $0CB6
    DB $CF,$21,$2E,$83,$11,$DB,$FF,$0E,$14,$06,$05,$77,$2C,$10,$FC,$19 ; $0CC6
    DB $0D,$20,$F6,$C9,$2D,$87,$06,$48,$47,$FA,$F5,$39,$83,$A7,$B1,$F5 ; $0CD6
    DB $6D,$83,$48,$47,$48,$39,$48,$EE,$8B,$37,$83,$67,$9E,$01,$01,$00 ; $0CE6
    DB $0F ; $0CF6
    ASSERT $ == $0CF7
NOVA_SCORE_MUSIC_WAIT:
    CALL $3831
    CALL $1857
    CALL NOVA_AWARD_CHALLENGE_SCORE ; Pay within three refreshes while the full total is visible.
    CALL $1617
    LD HL,$9465
    DEC (HL)
    RET NZ
    JP $0D42 ; One 255-frame hold, then the original cleanup and stage advance.
    ASSERT $ == $0D0B
; Only the new-credit initializer at $5F50 takes the normal-speed warp.
OPENING_WARP:
    LD A,$2B
    JP $5C9C
    ASSERT $ == $0D10
CHANCE_STANDARD_VECTOR:
    LD HL,$9D40
    JP $4EDB
    ASSERT $ == $0D16
NOVA_AWARD_CHALLENGE_SCORE:
    LD HL,$934E
    LD A,(HL)
    AND A
    JR Z,NOVA_AWARD_PARTIAL
    ; 1617 checks progress modulo 100,000 once per result refresh.
    ; A single 30,000 payment could hide a 75,000 milestone at 70..74k.
    DEC (HL)
    XOR A
    LD ($917E),A
    LD DE,$040E ; Four native 2,500 awards per refresh.
    LD B,D
NOVA_AWARD_PACKETS:
    RST $38
    DJNZ NOVA_AWARD_PACKETS
    RET
NOVA_AWARD_PARTIAL:
    LD HL,$917E
    RRD ; A was zero. Split BCD hits into ones in A and tens in (HL).
    LD C,A
    LD B,(HL)
    LD (HL),0
    LD DE,$040B
    LD A,B
    AND A
    CALL NZ,NOVA_AWARD_PACKETS
    LD A,C
    AND A
    RET Z
    INC A
    LD E,A
    RST $38
    RET
    ASSERT $ <= $0D42
    DEFS $0D42-$,$00

    DB $CD ; $0D42
    DB $2D,$3B,$3A,$26,$35,$32,$2C,$94 ; $0D43
    LD D,3
    CALL BONUS_HEADING ; Erase both rows and leave E=1A for the breakdown.
    DB $FF,$1C,$FF ; $0D50
    DB $1E,$1E,$FF ; $0D53
    LD A,(BONUS_RESULT_BLANK) ; Formerly the leading space in URANUS.
    LD ($8652),A
    LD ($8632),A
    LD DE,$8692
    LD B,9 ; Cover both the centered total and partial calculation digits.
CLEAR_CHANCE_TOTAL:
    LD (DE),A
    RST $20
    LD A,(BONUS_RESULT_BLANK) ; RST $20 clobbers A.
    DJNZ CLEAR_CHANCE_TOTAL
    ASSERT $ == $0D6B
    JP $3B71 ; END_CHECK after the complete chance result.
    DB $36,$00,$11,$02,$04
    DB $18,$C4,$3A,$18,$44,$32,$2C,$94,$3A,$B0,$46,$32,$2B,$94,$3A,$F5 ; $0D73
    DB $57,$32,$03,$98,$32,$07,$98,$32,$0B,$98,$32,$0F,$98,$CD,$43,$0E ; $0D83
;0D97 waits for1BE0 to return A=0 after ship-center travel, then172E resets
;the ship and942C becomes4.20/21 still belong to the outgoing transition.
    DB $CD,$D4,$5D,$C9 ; $0D93
    CALL $3831 ; One star update per displayed frame.
    CALL FAST_TRAVEL
    AND A
    RET NZ
    CALL $172E
    CALL $5139 ; $0DA2 | Ship travel finished and172E reset it; replay LD A,(5859).
    LD ($942C),A
    ASSERT $ == $0DA8
    ; State 21 ends with the full round check on the same NMI as center
    ; seeding. Keep the sum in A and add two bytes per branch. L advances
    ; from 00 to 80 without crossing a page. The mode return at $4B7C
    ; reloads A and B, and the NMI restores the interrupted registers.
    LD HL,$0500
    XOR A
    LD B,64
NOVA_ROUND_SUM_PAIR:
    ADD A,(HL)
    INC L
    ADD A,(HL)
    INC L
    DJNZ NOVA_ROUND_SUM_PAIR
    ASSERT $ == $0DB4
    SUB $C9
    JP NZ,$0000
    RET
    ASSERT $ == $0DBA
    DB $3A,$69,$96,$A7,$CA,$75,$0D,$CD,$43
    DB $0E ; High byte of CALL 0E43.
    CALL SAVE_EMPTY_PARKED
    LD HL,$9609
    INC (HL)
    LD B,(HL)
    CALL Z,$165D ; Remember rollover before the native stage byte starts over.
    LD L,$0B
    INC (HL)
    LD A,(HL)
    CP 24
    JR C,STAGE_PHASE
    ; Only wrap the planet cycle. Regular stages still increment the
    ; current player's $960A at $0DFD, saturating at 17. Bonus stages
    ; leave it alone. The DIP remains a separate input at $4174.
    LD (HL),0
    JR STAGE_PHASE
    ASSERT $ == $0DDB
; $9609 is the original eight-bit display counter. After 256 boards,
; $961E bit 7 keeps the last workbook row and the current warp phase.
; The normal path returns the unmodified board byte.
TUNING_STAGE:
    LD A,($961E)
    OR A
    LD A,($9609)
    RET P
    AND 3
    OR $F0
    RET
    ASSERT $ == $0DE8
CACHE_TUNING_STAGE:
    LD ($9E31),A ; Cache the raw stage for CAP_LOAD_PROFILE's fast compare.
    IF TUNE_SPLIT_AIM
    LD HL,TUNE_FORMATION_TABLE ; TUNING_STAGE and loop division preserve HL.
    ENDIF
    JP TUNING_STAGE
    DEFS $0DF2-$,0
STAGE_PHASE:
    ASSERT $ == $0DF2
    LD A,B
    NOP ; Bonus now follows three combat waves: total9609&3=3 at0DF4.
    DB $E6,$03,$FE,$03,$28,$6F,$CD,$D4,$5D,$21,$0A,$96,$34,$7E,$FE ; $0DF4
    DB $12,$38,$02,$36,$11,$3E,$24,$32,$01,$96,$32,$05,$96,$AF ; $0E03
    LD ($961D),A ; Native regular-stage death marker clear.
    DB $32,$5E,$91,$32,$03,$96,$32,$0D,$96,$32,$2E,$90,$32,$3E,$91 ; $0E14
    DB $32,$02,$96,$32,$0E,$90,$32,$9E,$91 ; $0E23
    CALL $517C ; Clear9610, then prepare the survival rings before count-in.
    CALL PROG_EARLY_PREP ; Prepare changed Entry vectors before READY's wait.
    DB $21 ; $0E32
    DB $65,$94,$36,$78,$21,$2C,$94,$36,$14,$CD,$F2,$3A ; $0E33
    JP $5C9A ; Native transition cue; no survival targets during ship travel.
    RET ; $0E42
    ASSERT $ == $0E43
    ; Clear the first activity byte and 30 pairs. The two view
    ; banks share the same pair loop with a four-byte stride.
    CALL $9B68
    XOR A
    LD DE,16
    LD B,30
    LD (HL),A
    ADD HL,DE
    CALL CLEAR_OBJECT_PAIRS
    LD HL,$9810
    LD E,4
    LD B,28
    CALL CLEAR_OBJECT_PAIRS
    LD HL,$9900
    LD B,7
CLEAR_OBJECT_PAIRS:
    LD (HL),A
    ADD HL,DE
    LD (HL),A
    ADD HL,DE
    DJNZ CLEAR_OBJECT_PAIRS
    RET
; 0E+67 = 41+34 preserves the 0D50..0D5C integrity sum at 4C6D.
    ASSERT $ == $0E67
BONUS_RESULT_BLANK:
    DB $83,0
    ASSERT $ == $0E69
; Restore native special-stage preparation and planet travel music.
    CALL $5152 ; Clear survival mode; replay native special-stage preparation.
    CALL $5D9E ; Native travel cue15; approach starts full tune29.

    DB $3E,$33,$32,$01 ; $0E6F
    DB $96,$32,$05,$96,$32,$AE,$91,$AF,$32,$0D,$96,$32,$2E,$90,$32,$3E ; $0E73
    DB $91,$32,$02,$96,$32,$7E,$91,$32,$5E,$91 ; $0E83
    CALL PROG_EARLY_PREP ; Refresh this bonus stage's loop before the first preview.
    DB $21,$65,$94 ; $0E90
    DB $36,$78,$3E,$0F,$32,$8E,$91,$3A,$42,$35,$32,$2C,$94,$C9 ; $0E93
    ASSERT $ == $0EA1
; The native 50-second attack trigger counts all state-7 ticks, including
; death. Give its 60-tick divider separate storage for each player.
    LD A,($9662)
    OR $18 ; Player index 0/1 selects $9F18/$9F19.
    LD L,A
    LD H,$9F
    INC (HL)
    LD A,(HL)
    SUB 60
    RET C
    LD (HL),A
    LD HL,$935E
    INC (HL)
    LD A,(HL)
    CP 50
    RET NZ
    LD ($91EE),A
    RET
    ASSERT $ == $0EBB
; Elapsed time in the existing player save. One group of 60 refreshes
; is exactly 99 hundredths. No rounding until the result is displayed.
PLAY_TICK:
    LD HL,$9606
    INC (HL)
    LD A,(HL)
    CP 60
    RET C
    LD (HL),0
    INC L
    INC (HL)
    RET NZ
    INC L
    INC (HL)
    RET
    ASSERT $ == $0ECB
    DB $21,$00,$98,$11,$04,$00,$AF,$06 ; $0ECB
    DB $3C,$77,$19,$10,$FC,$21,$00,$99,$06,$0E,$77,$19,$10,$FC,$21,$03 ; $0ED3
    DB $98,$06,$04,$77,$19,$10,$FC,$32,$FD,$A7,$32,$FC,$A7 ; $0EE3
    ASSERT $ == $0EF0
    ; Full screen changes, including a coin during the demo ($13A0).
    ; Clear Nova's relocated shot and mover views before the next bank
    ; copy. CAP_CLEAN returns DE=16 for the original actor erase below.
    CALL CAP_CLEAN
    LD HL,$9000
    LD B,$3B
CLEAR_SCREEN_ACTORS:
    LD (HL),0
    ADD HL,DE
    DJNZ CLEAR_SCREEN_ACTORS
    RET
    ASSERT $ == $0EFE
    DB $3A,$2C,$94,$F7,$11 ; $0EFE
    DB $0F,$00,$4C ; $0F03
    ASSERT $ == $0F06
CAPTION_WARP_NAME:
    LD DE,$85D4 ; THE + name fills the right end of the 22-cell row.
    LD BC,$0401 ; Four prefix cells, native flash color 1.
    SCF
    RET
    DB 0,0,$9E ; Preserve first byte of native 0F10 startup sum.
    DB $CD,$BB
    DB $01,$3A,$A9,$37,$2A,$AA,$37,$DF,$AC,$D6,$EB,$C2,$00,$00,$C3,$0B ; $0F13
    DB $08,$21,$4C,$0F,$E5,$3A,$2C,$94,$F7,$1A,$5E,$B6,$46,$C2,$24,$09 ; $0F23
    DB $35,$09,$39
    DW $3C7B,$A1DA ; Attract 5 loads the guide, 6 shows it, 7 starts the demo clear.
    DB $8F,$2E,$F4,$43,$5C,$05,$CE,$86,$01 ; $0F3A (FAILURE at $0F40)
    DB $93,$EE,$48,$8B,$F5,$6D,$0F,$9E,$40,$3A,$2B,$94,$3D,$CC,$04,$38 ; $0F43 (padding at $0F4B balances startup sum)
    DB $3A,$06,$94,$A7,$CA,$67,$0F,$3A,$F1,$00,$32,$2B,$94,$3A,$12,$01 ; $0F53
    DB $32,$2C,$94,$C9,$3A,$40,$94,$A7,$C8,$3A,$2E,$94,$E6,$18,$C8,$CD ; $0F63
    DB $CB,$0E,$CD,$88,$5C,$CD,$D4,$5D,$3A,$2E,$94,$CB,$67,$20,$05,$CB ; $0F73
    DB $5F,$20,$14,$C9,$3E,$FF,$32,$69,$96,$32,$58,$94,$3A,$41,$94,$32 ; $0F83
    DB $20,$96,$32,$40,$96,$18,$11,$AF,$32,$58,$94,$32,$40,$96,$3D,$32 ; $0F93
    DB $69,$96,$3A,$41,$94,$32,$20,$96,$3A,$D9,$06,$32,$2B,$94,$3A,$81 ; $0FA3
    DB $09,$32,$2C,$94,$3A,$00,$C0,$2F,$0F,$0F,$0F,$0F,$E6,$07,$32,$44 ; $0FB3
    DB $94,$C9,$40,$06,$60,$21,$50,$0D,$40,$03,$30,$01,$20,$01,$10,$01 ; $0FC3
    DB $00,$01,$F0,$01,$E0,$01,$D0,$01,$C0,$01,$B0,$01,$C0,$03,$B0,$01 ; $0FD3
    DB $A0,$01,$80,$0D,$70,$01,$60,$01,$50,$01,$40,$01,$FF,$40,$06,$60 ; $0FE3
    DB $21,$50,$0D,$40,$03,$30,$01,$20,$01,$10,$01,$00,$01,$F0,$01,$E0 ; $0FF3
    DB $01,$D0,$01,$C0,$01,$B0,$01,$C0,$03,$B0,$01,$A0,$01,$80,$0D,$70 ; $1003
    DB $01,$60,$01,$50,$06,$FE,$CD,$0F,$13,$C3,$9D,$59,$CD,$04,$38,$3A ; $1013
    DB $2C,$94,$F7,$9D,$13,$DE,$06,$5F,$15,$43,$10,$5A,$10,$D0,$15,$E0 ; $1023
    DB $15,$D0,$0E,$F0,$07,$20,$04,$40,$04,$60,$04,$80,$04,$D0,$0E,$FE ; $1033
    DB $CD,$B6,$0C,$3A,$2E,$94,$CB,$5F,$C2,$A0,$10,$3A,$06,$94,$3D,$C8 ; $1043
    DB $11,$17,$01,$FF,$C3,$0B,$08,$CD,$B6,$0C,$3A,$2E,$94,$CB,$67,$C2 ; $1053
    DB $8A,$10,$CB,$5F,$C2,$A0,$10,$3A,$FB,$85,$D6,$48,$C2,$FF,$07,$C9 ; $1063
    ; SCORE  STAGE NAME, native green at x8 y15.
    DW $86AF
    DB 6,$37,$DC,$B1,$6D,$0F,$83,$83,$37,$39,$EE,$9D,$0F,$83,$47,$EE,$3A,$0F,$9E
    DEFS $108A-$,0
    DB $21,$06,$94,$7E,$D6,$02,$27,$77,$3E ; $108A
    DB $FF,$32,$69,$96,$32,$58,$94,$CD,$5A,$13,$C3,$AB,$0F,$21,$06,$94 ; $1093
    DB $7E,$D6,$01,$27,$77,$3A,$58,$94,$AF,$32,$58,$94,$32,$40,$96,$3C ; $10A3
    DB $32,$69,$96,$CD,$5A,$13,$C3,$AB,$0F,$CD,$4F,$11,$CD,$C9,$11,$CD ; $10B3
    DB $88,$11,$CD,$0C,$12,$CD,$EB,$12,$C9,$00,$FE,$F0,$FD,$E0,$FD,$D0 ; $10C3
    DB $FD,$C0,$FD,$B8,$FD,$B0,$FD,$AC,$FD,$A8,$FD,$A4,$FD,$A0,$FD,$9C ; $10D3
    DB $FD,$98,$FD,$94,$FD,$90,$FD,$90,$FD,$8C,$FD,$8C,$FD,$20,$3A,$10 ; $10E3
    DB $15,$00,$AA,$00,$40,$F0,$15,$E0,$15,$D0,$0A,$FF,$1D,$87,$02,$83 ; $10F3
    DB $83,$83,$83,$83,$83,$83,$83,$83,$83,$83,$83,$83,$83,$83,$83,$83 ; $1103
    DB $83,$83,$9E,$4E,$5E,$4C,$5E,$4A,$5E,$48,$5E,$46,$DE,$48,$DE,$4A ; $1113
    DB $DE,$4C,$DE,$4E,$DE,$54,$5E,$52,$5E,$50,$5E,$46,$5E,$50,$DE,$52 ; $1123
    DB $DE,$54,$DE ; $1133
    INCLUDE "../warnings/publish.asm"
    DB $3A,$2E,$94,$0F ; $114F
    DB $0F,$0F,$21,$03,$94,$CB,$16,$7E,$E6,$07,$FE,$01,$C0,$CD,$72,$5C ; $1153
    DB $0E,$01,$C3,$F6,$11,$74,$F0,$48,$72,$7C,$F1,$48,$72,$84,$F4,$48 ; $1163
    DB $72,$8C,$00,$00,$72,$74,$F2,$48,$82,$7C,$F3,$48,$82,$84,$F5,$48 ; $1173
    DB $82,$8C,$00,$00,$82,$3A,$2E,$94,$21,$4A,$94,$0F,$0F,$CB,$16,$7E ; $1183
    DB $E6,$07,$FE,$01,$C0,$EB,$CD,$72,$5C,$21,$02,$94 ; $1193
    INCLUDE "../progression/radius-policy.asm"
    DB $5E,$4A,$80,$15,$A0,$05,$40,$05,$20,$15,$00 ; $11B8
    DB $5C,$E0,$20,$D0,$0A,$FF,$3A,$2E,$94,$21,$47,$94,$0F,$CB,$16,$7E ; $11C3
    DB $E6,$07,$FE,$01,$C0,$EB,$CD,$72,$5C,$21,$01,$94,$34,$EB,$23,$7E ; $11D3
    DB $C6,$10,$77,$47,$23,$7E,$90,$D0,$7E,$4F,$E6,$F0,$C6,$10,$2B,$ED ; $11E3
    DB $44,$86,$77,$3A,$40,$94,$A7,$20,$10,$79,$E6,$0F,$21,$06,$94,$86 ; $11F3
    DB $27,$77,$30,$02,$36,$99,$CD,$5A,$13,$3A,$01,$94,$A7,$C8,$21,$04 ; $1203
    DB $94,$7E,$A7,$20,$07,$36,$30,$3C,$32,$82,$C1,$C9,$35,$CA,$E6,$12 ; $1213
    DB $7E,$FE,$18,$C0,$AF,$32,$82,$C1,$C9,$21,$3F,$94,$7E,$A7,$28,$71 ; $1223
    DB $FE,$22,$30,$31,$FE,$02,$28,$30,$35,$28,$68,$DD,$21,$00,$93,$FD ; $1233
    DB $21,$00,$99,$06,$0B,$C5,$CD,$C5,$4E,$FD,$36,$01,$28,$FD,$36,$02 ; $1243
    DB $08,$11,$04,$00,$FD,$19,$DD,$19,$DD,$19,$DD,$19,$DD,$19,$C1,$10 ; $1253
    DB $E4,$3E,$01,$A7,$C9,$35,$18,$F9,$35,$21,$50,$5D,$06,$40,$97,$AE ; $1263
    DB $23,$10,$FC,$C6,$E7,$C2,$92,$18,$FD,$21,$00,$98,$DD,$21,$00,$90 ; $1273
    DB $DD,$36,$00,$FF,$21,$00,$93,$11,$10,$00,$AF,$06,$0B,$77,$19,$10 ; $1283
    DB $FC,$21,$00,$99,$06,$2C,$77,$2C,$10,$FC,$32,$76,$94,$32,$3E,$92 ; $1293
    DB $C9,$AF,$C9,$AF,$32,$FD,$A7,$C9,$20,$35,$00,$12,$20,$05,$40,$05 ; $12A3
    DB $60,$05,$80,$2A,$70,$05,$60,$05,$50,$05,$40,$05,$30,$05,$20,$05 ; $12B3
    DB $10,$05,$F0,$05,$E0,$05,$D0,$05,$C0,$05,$B0,$05,$A0,$05,$90,$05 ; $12C3
    DB $80,$1A,$90,$15,$B0,$0A,$FF,$22,$85,$05,$37,$39,$EE,$9D,$0F,$83 ; $12D3
    DB $83,$83,$9E,$21,$01,$94,$35,$C9,$3A,$02,$94,$A7,$C8,$21,$05,$94 ; $12E3
    DB $7E,$A7,$20,$07,$36,$30,$3C,$32,$83,$C1,$C9,$35,$28,$09,$7E,$FE ; $12F3
    DB $18,$C0,$AF,$32,$83,$C1,$C9,$21,$02,$94,$35,$C9,$3A,$31,$94,$E6 ; $1303
    DB $0F,$FE,$0F,$20,$05,$21,$40,$94,$36,$FF,$21,$3E,$13,$CF,$32,$49 ; $1313
    DB $94,$3A,$31,$94,$0F,$0F,$0F,$0F,$E6,$0F,$FE,$0F,$20,$05,$21,$40 ; $1323
    DB $94,$36,$FF,$21,$3E,$13,$CF,$32,$4C,$94,$C9,$01,$02,$03,$04,$05 ; $1333
    DB $06,$07,$11,$13,$15,$21,$22,$24,$31,$33,$01 ; $1343
; Reuse the six retired duplicate name records for the common draw/erase
; decoder. A = text ID. Return DE = tile, HL = name, C = color.
; Carry marks a prefixed record, with its prefix length in B.
    ASSERT $ == $134E
CAPTION_RECORD:
    LD B,A
    LD HL,$40A6
    RST $10
    EX DE,HL
    LD E,(HL)
    INC HL
    LD D,(HL)
    JP $2ADF ; CAPTION_KIND
    ASSERT $ == $135A
    DB $0E,$10,$11,$7F,$84,$21,$06,$94,$CD
    DB $7F,$07,$C9,$2A,$C1,$94,$7D,$AC,$2F,$87,$87,$ED,$6A,$22,$C1,$94 ; $1363
    DB $ED,$5F,$85,$AC,$C9,$D0,$20,$E0,$0C,$F0,$04,$00,$08,$FE,$D9,$21 ; $1373
    DB $BF,$94,$11,$C0,$94,$01,$10,$00,$ED,$B8,$21,$C0,$94,$3A,$B7,$94 ; $1383
    DB $AE,$32,$B0,$94,$21,$00,$94,$86,$D9,$C9,$CD,$92,$4E,$CD,$CB,$0E ; $1393
    DB $CD,$D6,$01,$CD,$88,$5C,$CD,$D4,$5D,$21,$C7,$4B,$AF,$47,$86,$23 ; $13A3
    DB $10,$FC,$D6,$C8,$C2,$AB,$0F,$C3,$0B,$08,$3E,$FB,$32,$3B,$94,$CD ; $13B3
    DW $3EED ; RANK_WAIT, including the ordinary star update
    DB $21,$65,$94,$35,$7E,$FE,$3C,$CA,$B0,$5D,$A7,$C0,$3A,$62 ; $13C5
    DB $96,$A7,$21,$40,$96,$28,$03,$21,$20,$96,$7E,$A7,$C2,$E5,$13,$C3 ; $13D3
    DB $0B,$08,$CD,$D6,$01,$CD,$43,$0E,$3A,$62,$96,$3C,$E6,$01,$32,$62 ; $13E3
    DB $96,$3E,$5A,$32,$65,$94,$3A,$F4,$24,$32,$2C,$94,$C9,$21,$0C,$14 ; $13F3
    DB $11,$B0,$94,$01,$11,$00,$ED,$B0,$C9,$FF,$05,$F6,$80,$32,$17,$9C ; $1403
    DB $C9,$DD,$21,$74,$98,$FD,$BF,$24,$AE,$46,$0A,$87,$0F,$A7,$F5,$FA ; $1413 | YUPITER starts at $1420
    DB $48,$39,$0F,$6D,$9E,$21,$F4,$4A,$11 ; $1423
    DB $40,$9B ; $142C
    DB $01,$28,$00,$ED,$B0 ; $142E
    DB $C9,$72,$85,$01,$6E,$6E,$83,$FA,$39,$37,$9E ; $1433
    ASSERT $ == $143E
    LD A,$13 ; SCORE, STAGE, NAME, shared with the attract table.
    CALL $07E4
    LD HL,$9B40
    LD DE,$8771 ; Rank x2, score x5..12, stage x16..18, initials x21..23.
    LD B,5
RANK_NEXT:
    PUSH BC
    PUSH DE
    PUSH HL
    LD A,B
    LD HL,$3355-1 ; RANK_COLORS
    RST $08
    LD C,A
    POP HL
    CALL $1476 ; Returns HL at next record, DE after initials.
    CALL $3D49 ; Display cleared stage or ALL in matching row color.
    POP DE
    POP BC
    INC E
    INC E
    DJNZ RANK_NEXT
    RET
    ASSERT $ == $1462
; Both rows of the same 16x16 ship as the HUD. Return DE at the count.
END_SHIP:
    LD HL,$4D18
    LD C,$22
    CALL $3C49
    JP $3C49
    ASSERT $ == $146D
; A non-qualifying loss erases the original player/game-over labels.
    LD D,3
    RST $38
    LD E,11
    RST $38
    JP $13D1
    DEFS $1476-$,0
    ASSERT $ == $1476
    INCLUDE "../scoring/score-leader-row.asm"
    DB $85,$69,$84,$69,$84,$69,$84,$69 ; $14DB
    DB $83,$E9,$84,$E9,$84,$E9,$84,$E9,$8A,$69,$89,$69,$88,$69,$87,$69 ; $14E3
    DB $86,$E9,$87,$E9,$88,$E9,$89,$E9,$92,$79,$90,$79,$8E,$79,$8C,$79 ; $14F3
    DB $8B,$E9,$8C,$F9,$8E,$F9,$90,$F9,$9C,$79,$9A,$79,$98,$79,$96,$79 ; $1503
    DB $94,$F9,$96,$F9,$98,$F9,$9A,$F9,$A6,$79,$A4,$79,$A2,$79,$A0,$79 ; $1513
    DB $9E,$F9,$A0,$F9,$A2,$F9,$A4,$F9,$0F,$87,$0E,$FA,$F5,$37,$7F,$83 ; $1523
    DB $37,$39,$EE,$6D,$39,$83,$B5,$F5,$39,$39,$B1,$47,$9E ; $1533
; Equivalent chance27 records now use3023 with rotation160/reversal. Only
;1540-154B/1550-155E are reclaimed; keep borrowed154C=1F/154F=29 and both sums.
ENTRY_REGULAR_ICONS:
    DB $01,$04,$06,$09,$0C,$0E,$10,$27,$34,$38,$00,$00
    ASSERT $ == $154C
    DB $1F,$20,$89,$29 ; $154C | Native borrowed1F/29 remain exact.
    ASSERT $ == $1550
ENTRY_BONUS_ICONS:
    DB $6A,$6D,$70,$77,$81,$86,$90,$95,$43,$4B,$58,$5C
    ASSERT $ == $155C
ENTRY_RESUME_STATE_BALANCE:
    DB $79 ; Unreachable; preserve1FF3's sum1556..15D5=6C and native state.
    DEFS $155F-$,$00
    ASSERT $ == $155F
    DB $11,$00,$01,$FF ; $155F
    INC E
    RST $38
    LD D,1
    LD A,($9443)
    ADD A,$0F ; One of four centered rules in text records 15..18.
    LD E,A
    RST $38
    DEFS $1574-$,0
    DB $1E,$15,$FF,$3A,$06,$94,$FE,$02,$30,$18,$1E,$16,$FF,$21,$C1 ; $1574
    DB $24,$0E,$00,$3A,$2C,$94,$96,$23,$0D,$20,$FB,$EE,$1E,$32,$2C,$94 ; $1583
    DB $C3,$0B,$08,$1E,$17,$FF,$3A,$E8,$05,$32,$2C,$94,$C9 ; $1593
    INCLUDE "../scoring/score-leader-insert.asm"
    INCLUDE "../scoring/lives-award.asm"
    DB $0A,$87,$06,$0F,$EE,$6D,$93,$83,$83,$83,$9E ; $1662 EARF, IDs 25 and 2B
    ASSERT $ == $166D
; Shared (angle, route) deltas, addressed by low byte from the templates.
    DB $00,$00
    DB $00,$01
    DB $00,$FF
    DB $02,$FF
    DB $04,$00
    DB $06,$FF
    DB $08,$FF
    DB $FE,$01
    DB $FC,$00
    DB $FA,$00
    DB $00,$02
    DB $00,$FD
    DEFS $1686-$,0
    DB $21,$EE,$90,$7E,$A7,$28,$1A,$35,$20,$38,$3A,$DE,$90 ; $1686
    DB $47,$3A,$44,$94,$87,$87,$D6,$0C,$ED,$44,$80,$32,$7E,$93,$AF,$32 ; $1693
    DB $9E,$93,$18,$21,$21,$7E,$93,$7E,$A7,$20,$19,$3A,$AE,$90,$A7,$28 ; $16A3
    DB $14,$47,$3A,$44,$94,$87,$87,$D6,$0C,$80,$32,$EE,$90,$3E,$01,$32 ; $16B3
    DB $9E,$93,$18,$01,$35,$21,$BE,$90,$7E,$A7,$28,$01,$35,$21,$FE,$90 ; $16C3
    DB $7E,$A7,$28,$01,$35,$21,$6E,$90,$7E,$A7,$28,$01,$35,$21,$0E,$91 ; $16D3
    DB $7E,$A7,$28,$01,$35,$3A,$00,$94,$E6,$01,$C8,$21,$AD,$93,$7E,$A7 ; $16E3
    DB $28,$01,$35,$21,$CE,$92,$7E,$A7,$28,$01,$35,$C9,$47,$0F,$0F,$0F ; $16F3
    DB $0F,$E6,$0F,$28,$09,$CD,$14,$17,$EB,$11,$E0,$FF,$19,$EB,$78,$E6 ; $1703
    DB $0F,$21,$62,$33,$CF,$12,$CB,$92,$79,$12,$CB,$D2,$C9 ; $1713

; 9407 selects complemented9430 or942F. Returns movement bits0..3 and fire bit4; no RAM seeding needed.
READ_SELECTED_PLAYER_INPUT:
    LD A,(0x9407) ; $1720 | 3A0794
    AND A ; $1723 | A7
    LD HL,0x9430 ; $1724 | 213094
    JR NZ,0x172c ; $1727 | 2003
    LD HL,0x942f ; $1729 | 212F94
    LD A,(HL) ; $172C | 7E
    RET ; $172D | C9
    DB $FD,$21,$00,$98,$DD,$21,$00,$90,$06,$40,$3A,$07,$94,$A7,$28,$02 ; $172E
    DB $06,$C0,$DD,$70,$01,$3A,$6D,$06,$32,$00,$90,$DD,$21,$10,$90,$3A ; $173E
    DB $88,$06,$47,$3E,$01,$11,$10,$00,$DD,$77,$0F,$3C,$DD,$19,$10,$F8 ; $174E
    DB $3A,$1B,$01,$32,$3F,$94,$32,$FD,$A7,$3A,$69,$96,$A7,$20,$23,$3A ; $175E
    DB $62,$06,$32,$00,$90,$CD,$1F,$19,$3A,$50,$94,$3D,$E6,$03,$21,$B7 ; $176E
    DB $17,$D7,$1A,$3C,$32,$38,$94,$21,$39,$94,$73,$2C,$72,$AF,$32,$4E ; $177E
    DB $92,$C9,$DD,$21,$00,$93,$FD,$21,$00,$99,$21,$FF,$17,$06,$0B,$11 ; $178E
    DB $04,$00,$3A,$07,$94,$A7,$28,$19,$7E,$C6,$0D,$2F,$FD,$77,$03,$23 ; $179E
    DB $7E,$C6,$07,$2F,$FD,$77,$00,$18,$11,$C2,$1D,$2F,$1D,$4A,$1E,$97 ; $17AE
    DB $1E,$7E,$23,$FD,$77,$03,$7E,$FD,$77,$00,$23,$FD,$36,$01,$00,$FD ; $17BE
    DB $36,$02,$00,$3A,$07,$94,$0F,$E6,$80,$86,$23,$DD,$77,$01,$DD,$36 ; $17CE
    DB $00,$FF,$FD,$19,$DD,$19,$DD,$19,$DD,$19,$DD,$19,$10,$B4,$FD,$36 ; $17DE
    DB $00,$00,$FD,$36,$01,$00,$FD,$36,$02,$00,$FD,$36,$03,$00,$C3,$3F ; $17EE
    DB $5D,$34,$03,$F0,$28,$E8,$00,$34,$CE,$10,$44,$B8,$20,$5C,$A8,$30 ; $17FE
    DB $78,$A0,$40,$94,$A8,$50,$AC,$B8,$60,$BC,$CE,$70,$C8,$E8,$80,$BC ; $180E
    DB $03,$90 ; $181E
    ASSERT $ == $1820
CAPTION_DESTINATION:
    CP 6
    LD B,10 ; GO TO THE + space. Keep the planet-specific color.
    JP NC,CAPTION_WARP_NAME
    RET
    DEFS $182B-$,0
    DB $21,$38,$94
    DB $7E,$47,$E6,$3F,$28,$07,$3D,$28,$04,$05,$70,$18,$0F,$23,$5E,$23 ; $182E
    DB $56,$13,$72,$2B,$73,$EB,$7E,$1B,$3C,$12,$18,$E1,$78,$CB,$7F,$C2 ; $183E
    DB $CC,$18,$CB,$77,$20,$44,$C3,$10,$19 ; $184E

; IX9000/IY9800; state0 inactive, FF live, other states use death/transition work. Motion goes through1720/191F.
UPDATE_PLAYER_OBJECT:
    DB $DD,$21,$00,$90,$FD,$21,$00,$98,$DD,$7E,$00,$A7,$C8,$3C,$C2,$4B ; $1857
    DB $1A,$3A,$69,$96,$A7,$CA,$2B,$18,$CD,$20,$17,$E6,$0F,$CA,$10,$19 ; $1867
    DB $21,$1F,$1D,$CF,$47,$3A,$07,$94,$A7,$28,$04,$78,$C6,$80,$47,$DD ; $1877
    DB $7E,$01,$90,$CA,$10,$19,$C6,$02,$FE,$05,$DA,$09,$19,$FE,$80,$30 ; $1887
    DB $34,$3A,$3C,$94,$CB,$7F,$20,$02,$3E,$7F,$3C,$FE,$90,$38,$03,$3A ; $1897
    DB $74,$4B,$32,$3C,$94,$E6,$0F,$21,$C7,$19,$D7,$DD,$66,$01,$DD,$6E ; $18A7
    DB $05,$19,$DD,$74,$01,$DD,$75,$05,$7C,$D6,$40,$32,$0D,$90,$D6,$80 ; $18B7
    DB $32,$0C,$90,$18,$53,$3A,$3C,$94,$CB,$77,$20,$03,$3A,$2D,$12,$3C ; $18C7
    DB $FE,$50,$38,$03,$3A,$B5,$00,$32,$3C,$94,$E6,$0F,$21,$F5,$19,$D7 ; $18D7
    DB $DD,$66,$01,$DD,$6E,$05,$19,$DD,$74,$01,$DD,$75,$05,$7C,$C6,$40 ; $18E7
    DB $32,$0D,$90,$C6,$80,$32,$0C,$90,$18,$1E,$3E,$00,$32,$85,$C1,$C3 ; $18F7
    DB $AF,$4F,$DD,$70,$01,$DD,$36,$05,$00,$3A,$01,$90,$32,$0C,$90,$32 ; $1907
    DB $0D,$90,$3A,$05,$41,$32,$3C,$94 ; $1917

; Angle9001 generates derived values9006..900B and orientation-driven graphics output via19A1/1A15/5EAD.
BUILD_PLAYER_SPRITE_PIECES:
    INCLUDE "../progression/delta-policy.asm"
    DB $DD,$7E,$01,$CD,$A1,$19,$DD,$77,$03,$78,$D6,$C0,$CD,$A1,$19 ; $1940
    DB $DD,$77,$02,$DD,$7E,$01,$C6,$04,$4F,$0F,$E6,$7C,$CD,$15,$1A,$79 ; $194F
    DB $0F,$0F,$0F,$E6,$1F,$4F,$87,$87,$81,$21,$AD,$5E,$DF,$06,$00,$3A ; $195F
    DB $0E,$93,$A7,$28,$02,$06,$02,$3A,$00,$94,$0F,$E6,$01,$80,$47,$7E ; $196F
    DB $80,$FD,$77,$02,$FD,$77,$06,$FD,$77,$0A,$FD,$77,$0E,$23,$7E,$FD ; $197F
    DB $77,$01,$23,$7E,$FD,$77,$05,$23,$7E,$FD,$77,$09,$23,$7E,$FD,$77 ; $198F
    DB $0D,$C9 ; $199F

; Quadrant folding of angle using low6 bits and table5DDA; signs/quadrants applied from original high bits.
ANGLE_COMPONENT_LOOKUP:
    DB $47,$E6,$3F,$28,$18,$CB,$70,$28,$04,$4F,$3E,$40,$91,$21,$DA,$5D ; $19A1
    DB $CF,$CB,$78,$28,$05,$4F,$3E,$80,$91,$C9,$C6,$80,$C9,$3E,$68,$CB ; $19B1
    ; First acceleration entries at 19C7/19F5 are -1/+1 so a tap moves
    ; even when the previous fractional position would round it away.
    DB $70,$20,$EE,$AF,$18,$EB,$00,$FF,$5C,$FF,$4A,$FF,$38,$FF,$26,$FF ; $19C1
    DB $14,$FF,$02,$FF,$F0,$FE,$DE,$FE,$CC,$FE,$BA,$FE,$A8,$FE,$96,$FE ; $19D1
    DB $84,$FE,$72,$FE,$60,$FE,$34,$87,$01,$8F,$83,$2A,$EE,$6D,$FA,$37 ; $19E1 | 2 WARPS TO
    DB $83,$39,$B1,$9E,$00,$01,$A4,$00,$B6,$00,$C8,$00,$DA,$00,$EC,$00 ; $19F1
    DB $FE,$00,$10,$01,$22,$01,$34,$01,$46,$01,$58,$01,$6A,$01,$7C,$01 ; $1A01
    DB $8E,$01,$A0,$01 ; $1A11

; Four-byte offset record at5E2D plus object coordinates places four8x16 hardware pieces. No spare sprite claim.
PLACE_PLAYER_SPRITE_PIECES:
    DB $21,$2D,$5E,$DF,$46,$23,$DD,$56,$02,$7A,$80,$FD,$77,$03,$FD,$77 ; $1A15
    DB $07,$46,$23,$DD,$5E,$03,$7B,$80,$FD,$77,$00,$C6,$08,$FD,$77,$04 ; $1A25
    DB $46,$23,$7A,$80,$FD,$77,$0B,$FD,$77,$0F,$46,$7B,$80,$FD,$77,$08 ; $1A35
    DB $C6,$08,$FD,$77,$0C,$C9,$DD,$7E,$00,$FE,$F0,$38,$12,$DD,$36,$00 ; $1A45
    DB $B4,$CD,$6E,$5D,$3E,$12,$32,$BE,$91,$3E,$FF,$32,$CE,$91,$C9,$21 ; $1A55
    DB $BE,$91,$7E,$A7,$28,$1C,$35,$3A,$00,$94,$0F,$0F,$E6,$0F,$47,$FD ; $1A65
    DB $7E,$02,$E6,$C0,$80,$FD,$77,$02,$FD,$77,$06,$FD,$77,$0A,$FD,$77 ; $1A75
    DB $0E,$C9,$21,$CE,$91,$7E,$A7,$CA,$4D,$1B,$35,$FE,$FF,$28,$58,$FD ; $1A85
    DB $21,$00,$99,$DD,$21,$00,$93,$11,$04,$00,$01,$10,$00,$D9,$06,$0E ; $1A95
    DB $21,$E2,$1A,$3A,$CE,$91,$0F,$0F,$0F,$0F,$E6,$0F,$DF,$4E,$FD,$7E ; $1AA5
    DB $00,$FE,$02,$38,$19,$FD,$7E,$03,$FE,$02,$38,$1B,$C5,$CD,$BF,$4E ; $1AB5
    DB $3A,$00,$94,$0F,$0F,$E6,$0F,$FD,$77,$02,$C1,$FD,$71,$01,$D9,$FD ; $1AC5
    DB $19,$DD,$09,$D9,$10,$D8,$C9,$FD,$36,$00,$00,$18,$F1,$5A,$5A,$5A ; $1AD5
    DB $59,$58,$58,$BC,$86,$04,$9E,$FD,$21,$00,$99,$DD,$21,$00,$93,$11 ; $1AE5
    DB $10,$00,$01,$04,$00,$D9,$3A,$01,$90,$C6,$40,$4F,$06,$0E,$3A,$03 ; $1AF5
    DB $90,$5F,$3A,$02,$90,$57,$FD,$72,$03,$FD,$73,$00,$78,$87,$87,$87 ; $1B05
    DB $87,$C6,$C0,$81,$DD,$77,$01,$FD,$36,$01,$67,$FD,$36,$02,$00,$DD ; $1B15
    DB $36,$00,$FF,$D9,$DD,$19,$FD,$09,$D9,$10,$DB,$3E,$50,$32,$CE,$91 ; $1B25
    DB $32,$FD,$A7,$FD,$21,$00,$98,$FD,$36,$03,$00,$FD,$36,$07,$00,$FD ; $1B35
    DB $36,$0B,$00,$FD,$36,$0F,$00,$C9,$AF,$32,$00,$90,$FD,$36,$03,$00 ; $1B45
    DB $FD,$36,$07,$00,$FD,$36,$0B,$00,$FD,$36,$0F,$00,$32,$00,$93,$32 ; $1B55
    DB $10,$93,$32,$20,$93 ; $1B65
; Death completion retires relocated bullet pictures before the ordinary
; fourteen-particle erase. Helper returns A0/BC0038; native pointers follow.
    CALL CAP_DEATH_SHOTS ; $1B6A
    LD HL,$9900
    LD DE,$9901
    DB $36,$00 ; $1B73
; Native check1B77 sums0560..065F. Original sum9E plus operand1B81=62 returns00.
    DB $ED,$B0,$21,$60,$05,$AF,$47,$86,$23,$10,$FC,$C6 ; $1B75
    DB $58 ; $1B81 | Native attract checksum compensation for foreground/HUD targets.
    DB $C2,$00,$00 ; $1B82
    DB $C9,$DD,$21,$00,$90,$FD,$21,$00,$98,$21,$00,$80,$DD,$56,$02,$1E ; $1B85
    DB $00,$A7,$ED,$52,$CD,$C3,$1B,$DD,$74,$06,$DD,$75,$07,$21,$00,$80 ; $1B95
    DB $DD,$56,$03,$1E,$00,$A7,$ED,$52,$CD,$C3,$1B,$DD,$74,$08,$DD,$75 ; $1BA5
    DB $09,$DD,$36,$0A,$00,$DD,$36,$0B,$00,$DD,$36,$0C,$FF,$C9 ; $1BB5
    ASSERT $ == $1BC3
; Divide the signed displacement by 128. Carry from SBC supplies bit 16.
; Keep $1BCB = CB (borrowed by the shot code). Both callers reload B.
    RR H
    RR L
    SRA H
    RR L
    SRA H
    RR L
    LD B,4
TRAVEL_SHIFT:
    SRA H
    RR L
    DJNZ TRAVEL_SHIFT
    RET
    ASSERT $ == $1BD8
; Keep the original shrink, turn, radial wrap and arrival logic. Never
; step again after an odd final tick has cleared the ship view.
FAST_TRAVEL:
    CALL $1BE0
    OR A
    RET Z
    JP $1BE0
    ASSERT $ == $1BE0
    DB $FD,$21,$00,$98,$DD ; $1BE0
    DB $21,$00,$90,$DD,$46,$0C,$78,$FE,$EB,$CA,$32,$1C,$DA,$90,$1C,$FE ; $1BE5
    DB $F7,$CA,$61,$1C,$DD,$35,$0C,$78,$DD,$66,$02,$DD,$6E,$0A,$DD,$56 ; $1BF5
    DB $06,$DD,$5E,$07,$19,$DD,$74,$02,$DD,$75,$0A,$DD,$66,$03,$DD,$6E ; $1C05
    DB $0B,$DD,$56,$08,$DD,$5E,$09,$19,$DD,$74,$03,$DD,$75,$0B,$DD,$7E ; $1C15
    DB $01,$C6,$04,$0F,$E6,$7C,$CD,$15,$1A,$3E,$FF,$A7,$C9,$DD,$35,$0C ; $1C25
    DB $DD,$21,$10,$90,$FD,$21,$10,$98,$3A,$01,$90,$FD,$77,$03,$FD,$36 ; $1C35
    DB $00,$36,$DD,$36,$01,$40,$AF,$32,$03,$98,$32,$07,$98,$32,$0B,$98 ; $1C45
    DB $32,$0F,$98,$CD,$94,$2F,$CD,$BF,$4E,$C3,$2E,$1C,$DD,$35,$0C,$DD ; $1C55
    DB $7E,$01,$C6,$08,$0F,$0F,$0F,$0F,$E6,$0F,$87,$87,$21,$C0,$5F,$CF ; $1C65
    DB $CD,$8E,$19,$FD,$7E,$02,$CB,$EF,$E6,$F0,$C6,$09,$FD,$77,$02,$FD ; $1C75
    DB $77,$06,$FD,$77,$0A,$FD,$77,$0E,$C3,$F9,$1B,$FD,$21,$10,$98,$DD ; $1C85
    DB $21,$10,$90,$06,$02,$3A,$2C,$94,$CB,$67,$28,$02,$06,$30,$FD,$7E ; $1C95
    DB $00,$B8,$DA,$1A,$1D,$11,$C0,$00,$3A,$2C,$94,$CB,$67,$28,$03,$11 ; $1CA5
    DB $80,$01,$FD,$66,$00,$DD,$6E,$03,$19,$FD,$74,$00,$DD,$75,$03,$CD ; $1CB5
    DB $20,$17,$E6,$0F,$28,$49,$06,$80,$21,$1F,$1D,$CF,$47,$3A,$07,$94 ; $1CC5
    DB $A7,$28,$05,$3A,$6D,$00,$80,$47,$FD,$7E,$03,$90,$28,$31,$C6,$02 ; $1CD5
    DB $FE,$05,$38,$28,$FE,$80,$30,$12,$FD,$66,$03,$DD,$6E,$02,$01,$20 ; $1CE5
    DB $FF,$09,$FD,$74,$03,$DD,$75,$02,$18,$15,$FD,$66,$03,$DD,$6E,$02 ; $1CF5
    DB $01,$E0,$00,$09,$FD,$74,$03,$DD,$75,$02,$18,$03,$FD,$70,$03,$CD ; $1D05
    DB $94,$2F,$C3,$2E,$1C,$AF,$32,$10,$98,$C9,$00,$80,$00,$00,$C0,$A0 ; $1D15
    DB $E0,$00,$40,$60,$20,$00,$00,$00,$00,$00,$2D,$65,$08,$4B,$05,$47 ; $1D25
    DB $07,$46,$06,$47,$06,$47,$05,$7D,$77,$09,$51,$02,$A5,$07,$87,$06 ; $1D35
    DB $87,$06,$86,$05,$87,$05,$8B,$03,$7D,$4C,$0E,$4F,$08,$7D,$4D,$01 ; $1D45
    DB $97,$05,$9A,$05,$BD,$98,$1D,$71,$08,$49,$05,$47,$05,$47,$05,$48 ; $1D55
    DB $0A,$4C,$0C,$BD,$88,$11,$8D,$03,$89,$05,$87,$05,$88,$03,$59,$14 ; $1D65
    DB $4D,$09,$4A,$04,$64,$18,$7D,$48,$0D,$5F,$06,$4A,$04,$49,$02,$4B ; $1D75
    DB $06,$5A,$01,$B2,$2B,$93,$04,$7D,$5B,$C5,$A8,$06,$4B,$03,$49,$03 ; $1D85
    DB $57,$04,$4B,$06,$4D,$08,$4B,$05,$A8,$24,$9B,$23,$51,$07,$48,$07 ; $1D95
    DB $45,$07,$48,$04,$49,$05,$4A,$03,$4A,$3D,$3D,$3D,$3D,$0B,$B5,$C3 ; $1DA5
    DB $6D,$86,$0D,$FA,$8B,$EE,$A7,$0F,$6D,$83,$17,$83,$9E,$00,$FD,$EB ; $1DB5
    DB $7D,$53,$D4,$4F,$F2,$7D,$48,$CE,$87,$CB,$7D,$43,$DD,$45,$C9,$43 ; $1DC5
    DB $EA,$45,$E3,$7D,$42,$D8,$45,$CA,$49,$CB,$88,$08,$58,$2D,$B4,$16 ; $1DD5
    DB $89,$05,$A7,$06,$60,$0B,$49,$07,$46,$3D,$19,$7D,$7D,$41,$CA,$A6 ; $1DE5
    DB $27,$4E,$06,$48,$33,$45,$C7,$59,$C5,$A7,$3D,$15,$58,$2F,$4B,$0D ; $1DF5
    DB $45,$32,$60,$08,$94,$08,$85,$21,$99,$03,$4D,$28,$56,$3B,$53,$1A ; $1E05
    DB $8D,$17,$88,$C6,$95,$05,$55,$03,$BD,$83,$C4,$67,$CD,$90,$22,$81 ; $1E15
    DB $C4,$65,$0F,$89,$09,$88,$3D,$3D,$1E,$7D,$7D,$7D,$5F
    ASSERT $ == $1E32
    ; NO BONUS LIVES
    DB $16,$87,$05,$83,$83,$83,$47,$B1,$83,$B5,$B1,$47,$F5,$37,$83,$8B,$48,$AE,$0F,$37,$83,$83,$83,$9E
    DB $3D,$3D,$3A,$6B,$96,$3D,$3D,$3D,$01,$9D,$3D
    ASSERT $ == $1E55
    DB $03,$66,$1A,$6C,$2C,$BD,$BD,$9D,$03,$61,$05,$49,$03,$7D,$6D,$C3 ; $1E55
    DB $BD,$9A,$24,$62,$11,$4C,$06,$49,$03,$48,$06,$59,$05,$4A,$C1,$B8 ; $1E65
    DB $03,$57,$04,$49,$04,$49,$02,$49,$03,$54,$05,$4A,$09,$7D,$7D,$50 ; $1E75
    DB $0A,$7D,$7D,$5C,$3D,$70,$86,$0E,$9D,$EE,$3A,$0F,$83,$B1,$AE,$0F ; $1E85
    DB $6D,$9E,$7D,$BD,$9D,$20,$50,$52,$4F,$47,$52 ; $1E95..1E9F
    INCLUDE "../progression/spacing.asm"
    ASSERT $ == $1F19
REQUEST_BONUS_HEADING:
    ; Once per banner. Bit 7 distinguishes the stage from boot pages 1..6.
    ; The Konami CPU prepares the two native text records during the banner.
    LD A,($9609)
    OR $80
    LD ($A7F6),A
    JP $4E92 ; Displaced planet cleanup starts with XOR A.
    ASSERT $ == $1F24
BONUS_HEADING:
    LD B,C ; $5A93 and the command queue both preserve BC.
    LD E,$44
    RST $38
    LD E,$19
    RST $38
    INC E
    RET
    DEFS $1F30-$,0
    ASSERT $ == $1F30

; A7FD gate;9669 selects live input or attract timer. Four RLCA put firebit4 in carry; RL90CE retains edge history.
UPDATE_PLAYER_FIRE:
    JR NC,FIRE_RELEASE_ONLY
    LD A,($A7FD)
    AND A
    JR NZ,FIRE_RELEASE_ONLY
    LD A,($9669)
    AND A
    JP Z,$1FC2
    CALL $1720
    RLCA
    RLCA
    RLCA
    RLCA
    LD HL,$90CE
    RL (HL)
    LD A,(HL)
    AND 3
    DEC A
    JR Z,ALLOCATE_PLAYER_SHOT
FIRE_ADVANCE:
    LD A,1
FIRE_PUBLISH:
    LD ($A701),A
    JP $204A
FIRE_RELEASE_ONLY:
    LD A,1
    LD ($A701),A
    RET
    ASSERT $ == $1F5F
ALLOCATE_PLAYER_SHOT:
    LD A,($9000)
    INC A
    JR NZ,FIRE_RELEASE_ONLY
    LD A,$10
    LD ($936E),A
    ; D still holds the display page from the ship refresh. E is the
    ; shot view offset (0,8,16). Scan in the same order in both modes.
    LD HL,$9300
    LD E,L ; Ship LDIR advanced the display pointer to offset 10h.
    LD A,($3504)
    LD B,A
FIRE_SCAN:
    LD A,(HL)
    AND A
    JR Z,FIRE_FOUND
    LD A,L
    ADD A,16
    LD L,A
    RRCA
    LD E,A
    DJNZ FIRE_SCAN
    JR FIRE_ADVANCE
FIRE_FOUND:
    LD A,($930E)
    AND A
    LD A,($9001)
    JP NZ,$2008
    LD (HL),$FF
    LD H,$99
    LD L,E
    CALL FIRE_PIECE
    CALL $5C8E
    LD BC,4
    JP $201D
FIRE_PIECE:
    ; A is the launch angle. HL advances by four bytes.
    LD (HL),$28
    INC L
    LD (HL),$5B
    INC L
    LD (HL),8
    INC L
    LD (HL),A
    INC L
    RET
SHOT_COPY_TAIL:
    LD C,32
    CALL $20F1 ; Two existing unrolled bursts, then byte 33.
    JP $04A9
    ASSERT $ == $1FAF
    DB $21,$A6,$40,$D7,$EB,$5E,$23,$56,$23,$23,$7E,$FE,$9E ; $1FAC
    DB $C8,$12,$23,$E7,$18,$F7,$21,$9E,$92,$35
    JP NZ,FIRE_ADVANCE
    DB $36,$06,$C3
    DW ALLOCATE_PLAYER_SHOT
    DB $CD,$F3,$22,$3E,$FB,$32,$3B,$94,$CD,$31,$38 ; $1FCC
    ASSERT $ == $1FD9
RESTORE_TURN:
    LD DE,$9600
    LD BC,32
    LD H,D
    LD L,C ; P1 at 9620. P2 follows one complete turn block later.
    LD A,($9662)
    AND A
    JR Z,RESTORE_TURN_COPY
    ADD HL,BC
RESTORE_TURN_COPY:
    LDIR
    ; Caption state 5 can queue the opening group before state 6 calls
    ; 4194. Refresh 9EAD from the incoming player's restored stage now.
    CALL CAP_LOAD_PROFILE
    ASSERT $ == $1FED
    CALL $172E
    CALL $3AF2
    ASSERT $ == $1FF3
    DB $21,$56,$15,$0E,$80,$3A,$2B,$94,$86 ; $1FF3
    DB $23,$0D,$20,$FB ; $1FFC
    ASSERT $ == $2000
