# Copyright name: COWNAMI

The variation changes `© KONAMI 1983` to `©COWNAMI 1983`. It consumes the
existing space after the copyright symbol, preserving the thirteen cells,
position, color, year, terminator and record capacity. No graphics chip, PROM,
RAM allocation or instruction timing changes.

Renderer07E4 selects a record through40A6, then reads destination, color and
literal tiles. Loop07EF stops at9E; each RST20 steps the destination back32.
Record37A8 is header `DB 86 02`, thirteen glyphs, then9E. Final glyphs are
`63 DC B2 B4 47 EE 3A 48 8E 2C 1A E9 73`. O B2=B1, W B4=2A, blank8E=83,
digit1 2C=17 and digit8 E9=E0 are exact sixteen-byte native glyph duplicates.
Year glyph37B5=1A stays unchanged: sound helper5CD4 borrows it as a command.

The initial rename regressed wave transitions. Native code0DA8 sums128 bytes
0500-057F and requiresC9; failure jumps0000. An intermediate title-protection
adjustment changed057A inside that range, causing a deliberate round-transition
reset. Final encoding leaves0500-06FF and its protection/state calculations
unchanged. Every build now enforces the round-end check and failure branch.

Protection also reads displayed tiles. 24E4 tests867B,00F9 tests863B,3523 reads
861B, and3911 checks869B/867B/865B. A=EE and M=3A stay in their original cells.
24E8 now compares W=B4 in867B. Its earlier LD A,(0808) supplied zero; that same
thirteen-cycle load now reads existing zero at0FFE. Pointer-byte delta
FE+0F-(08+08)=-03 cancels the comparison delta B4-B1=+03. Thus sum24C1-25C0
remains unchanged for state calculation1581. No storage is allocated; preserve
zero0FFE and blank83 at2AB9 as explicit read-only dependencies. 0711 borrows
that blank using its existing LD A,(nn), retaining the same value and timing.

All algorithms and conditional failure paths remain intact. Only two copyright
expected values change:

| Path | Preserved calculation | Variation |
| --- | --- | --- |
| 01C6 | Sum37A8-38A7 equals operand01D1 | 3F to9F |
| 3911 | Check O/W/N at869B/867B/865B | Expected B2/B4/47 |
| 01E1 | Sum3900-39EF equals operand01EC | 1E toBE |
| 056F | XOR3778-37F7 plus10 equals00 | Original XORF0 retained |
| 24CD | XOR0500-06FF plusD3 equals00 | Original XOR2D retained |
| 0DA8 | Sum0500-057F equalsC9 | Same data and failure branch. Nova [adds two bytes per loop](TESTING.md#round-end-timing). |
| 1B77 | Sum0560-065F plus62 equals00 | Original sum9E retained |
| 4569 | Negated sum055E-05DD plus9F produces state07 | Nova starts at 4567 and subtracts two bytes per iteration. All 128 reads and operand 4574 are retained. |
| 4C15 | XOR0100-01FF equalsA9 | 9F XOR BE = 3F XOR 1E |
| 4FB5 | Byte0000 plus sum0000-5FFF equals00 | Original routine/failure loop4FCC retained |

Existing ADD A,00 at3930 becomes ADD A,C2 to balance these constraints.
The result is unused. A enters asC0 (unchanged IX bytes02+63 plus L=5B),
now exiting82 with carry set. JP080B discards A; INC(942C) replaces flags
except carry. Caller0F4C loads the mode and decrements it: mode1 calls3804,
whose38EF helper clears carry with AND01 before a conditional use. Other
modes next execute the credit AND at0F56. NMI restores saved flags. The
transient carry therefore has no effect; length and timing stay unchanged.
Do not treat this local unused result as spare ROM storage.

35AE also indexes the3760 formation-coordinate table for challenge IDs36-39,
beyond its36 valid formation entries and into the text record. The long test
observed changed copies at909C/909D/90AC during the challenge wave. Challenge
routes use states0/1/4; they do not use formation-coordinate states2/6 or
transfer to formation. Leftover copies persist until slot reuse. The test
audits native coordinate consumers and requires zero reads for these IDs;
only those unused coordinate copies may differ in the state comparison.

The copyright-only change alters sixteen bytes, in gyrussk.1/.2. For that
change, the third main chip, Konami-1, graphics, PROMs and sound remain unchanged.
The later [enemy firepower](ENEMY_FIREPOWER.md) change has a separate scope.
Source-only tests verify exact
glyph aliases, visible year, sound-command borrower, borrowed constants,
protected ranges, permitted byte changes and native protection. Exact-package
MAME comparisons cover default-DIP attract/coin/start, and a long joystick/fire
run through real wave clears using the native255-lives DIP. Results are local
build artifacts. These observations do not establish complete gameplay,
sound quality or physical hardware timing/safety.
