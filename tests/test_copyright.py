"""Source-built checks for native glyph aliases and the borrowed blank constant."""
import json
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]


class CopyrightTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        sys.path.insert(0,str(ROOT/'tools'))
        cls.addClassCleanup(sys.path.pop,0)
        cls.manifest=json.loads((ROOT/'src/gyruss-nova/asm/manifest.json').read_text())
        cls.chips={c['name']:(ROOT/'src/gyruss-nova/build/chips'/c['name']).read_bytes()
                   for c in cls.manifest['chips']}

    def test_title_draw_guard_and_unused_profile_tail_compensation(self):
        import project
        game=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        self.assertEqual(sum(game[0x40a0:0x41a0])&255,0x1b)
        self.assertEqual(game[0x057f:0x058f],project.TITLE_DRAW_SUM_ROUTINE)
        # Changing the unused tail byte reproduces the missing-logo cause.
        chips=self.chips.copy()
        damaged=bytearray(chips['gyrussk.3']);damaged[0x12d]^=1;chips['gyrussk.3']=bytes(damaged)
        with self.assertRaisesRegex(ValueError,'057F'):
            project.structural(chips,self.manifest)

    def test_asteroid_still_computes_the_full_state_sum(self):
        import project
        main = (ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        self.assertEqual((main[0x4574] - sum(main[0x55e:0x5de])) & 255, 7)
        # A shorter loop or a missing second subtraction would still leave
        # the input bytes and the expected result intact. Guard the code too.
        for addr in (0x456c, 0x456f, 0x4570, 0x4572):
            with self.subTest(addr=hex(addr)):
                chips = self.chips.copy()
                damaged = bytearray(chips['gyrussk.3'])
                damaged[addr-0x4000] ^= 1
                chips['gyrussk.3'] = bytes(damaged)
                with self.assertRaisesRegex(ValueError, 'sum-derived state'):
                    project.structural(chips, self.manifest)

    def test_native_aliases_preserve_the_exact_glyph_storage(self):
        graphics = self.chips['gyrussk.4']
        # gfx_layout is a bijection over all16 bytes of each8x8 character.
        for selected, original in ((0xb2,0xb1),(0xb4,0x2a),(0x8e,0x83),(0x2c,0x17),(0xe9,0xe0)):
            with self.subTest(code=f'{selected:02X}'):
                self.assertEqual(graphics[selected*16:selected*16+16],graphics[original*16:original*16+16])

    def test_rename_preserves_record_size_year_checks_and_blank_fill(self):
        base = (ROOT/'src/originals/build/cpu-main.bin').read_bytes()
        game = (ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        self.assertEqual(len(game),24576)
        self.assertEqual(game[0x37a8:0x37b9],bytes.fromhex('db860263dcb2b447ee3a488e2c1ae9739e'))
        self.assertEqual(game[0x37b5],base[0x37b5])
        self.assertEqual(game[0x37b8],0x9e)
        self.assertEqual(game[0x0711:0x0714],bytes.fromhex('3ab92a'))
        self.assertEqual(game[0x2ab9],base[0x37ac])
        self.assertEqual(game[0x2ab9],0x83)
        allowed = {0x01d1,0x01ec,0x0712,0x0713,0x24e1,0x24e2,0x24e8,*range(0x37ac,0x37b8),0x3917,0x391b,0x391f,0x3931}
        self.assertEqual(game[0x3931],0xc2)
        self.assertEqual(game[0x24e0:0x24e3],bytes.fromhex('3afe0f'))
        self.assertEqual(game[0x0ffe],base[0x0808])
        self.assertEqual(game[0x0ffe],0)
        self.assertEqual(sum(game[0x24c1:0x25c1])&255,sum(base[0x24c1:0x25c1])&255)
        # Turn restore now primes the incoming loop before its first warning.
        self.assertEqual(game[0x1fea:0x1fed],bytes.fromhex('cddb9a'))
        allowed.update(range(0x1fd9,0x1fed))
        self.assertEqual(game[0x1ff3:0x2008],base[0x1ff3:0x2008])
        self.assertEqual(sum(game[0x1556:0x15d6])&255,0x6c)
        self.assertEqual(game[0x0500:0x05f4],base[0x0500:0x05f4])
        self.assertEqual(game[0x05f4:0x05f7],bytes.fromhex('c3a153'))
        # Command 6 now draws the numeric HUD. 42DC is erase-only.
        self.assertEqual(game[0x05f7:0x0685],
                         base[0x05f7:0x062c] + bytes.fromhex('ee42') + base[0x062e:0x0685])
        allowed.add(0x062c)
        self.assertEqual(game[0x06de:0x0700],base[0x06de:0x0700])
        # Explicit eight-character score handler; preserve the coupled XOR
        # and every byte borrowed as a constant by native callers.
        self.assertEqual(game[0x06d4],5)
        self.assertEqual(game[0x06d7],7)
        self.assertEqual(game[0x06d9],3)
        from functools import reduce
        self.assertEqual(reduce(int.__xor__,game[0x500:0x700]),0x2d)
        # Foreground prediction redirects only the idle jump; its address-byte
        # XOR is unchanged. Preserve the native title algorithm/failure branch.
        self.assertEqual(game[0x05f5]^game[0x05f6],base[0x05f5]^base[0x05f6])
        self.assertEqual((sum(game[0x560:0x660])+game[0x1b81])&255,0)
        allowed.update((0x05f5,0x05f6,0x1b81))
        allowed.add(0x3042) # Previously requested lower READY record destination.
        # Eight-character score storage/renderer, full-width ranking and
        # corresponding native consumers. Integrity compensation stays in
        # unreachable06DC/155C/1616; only source-built code is compared.
        for lo,hi in ((0x685,0x6de),(0x70d,0x711),(0x755,0x77f),(0x79e,0x7e4),
                      (0x142c,0x142e),(0x143e,0x14db),(0x15a0,0x1617),
                      (0x1632,0x1634),(0x1637,0x1639),(0x4af4,0x4b1c),
                      (0x4bc1,0x4bc3),(0x4cf0,0x4cf3),(0x5f73,0x5f7f)):
            allowed.update(range(lo,hi))
        # Appearance and last-enemy events restart/override the forward cue clock.
        allowed.update((0x26cd,0x26ce,0x2a85,0x2a86))
        # Nova fire v1 changes only the reconstructed firing span plus the
        # address of a discarded load used to retain the full native sum.
        allowed.update(range(0x2bb3,0x2d1a))
        # Art-phase sharing, parked stride setup and exact shot division.
        allowed.update(range(0x2d1a,0x2d4f))
        allowed.update(range(0x2d5c,0x2e0c))
        allowed.update(range(0x3398,0x345c)) # Explicit combined logo; same196-cell native map.
        # Loop tuning: reclaimed exact parameter alias, compact loader/vector hook.
        allowed.update(range(0x4122,0x4131))
        allowed.update(range(0x4194,0x41df))
        allowed.update(range(0x417e,0x4181)) # Four-byte parameter rows.
        allowed.update(range(0x418e,0x4191)) # Identical later phases cap to1.
        allowed.update(range(0x41df,0x4251)) # Pointer pairs and queued direction policy.
        allowed.update(range(0x4ecb,0x4edb))
        allowed.update(range(0x26e2,0x26ef)) # Earlier no-fire chance-entry branch.
        allowed.update((0x5fb0,0x5fb1))
        # Spinner feature: one death call, the reconstructed136-byte spawn
        # body, three per-actor angle reads, two shape selectors and the native
        # sum-derived-state constant. All other CPU bytes remain guarded below.
        allowed.update(range(0x0911,0x0914))
        allowed.update(range(0x3481,0x3509))
        allowed.update((0x4288,0x4647,0x471c))
        for address in (0x464f,0x4670,0x4690):allowed.update(range(address,address+3))
        # Always show the existing orb group before regular-wave completion.
        allowed.update(range(0x09b1,0x09b4))
        allowed.update(range(0x2305,0x232a))
        allowed.update(range(0x3257,0x3263))
        allowed.add(0x32d3) # Pending groups reserve four existing actor slots.
        allowed.update(range(0x2b03,0x2b22)) # Bounded native opening awards; table stays exact.
        allowed.update(range(0x2aeb,0x2b22))
        allowed.update(range(0x2a4b,0x2a84))
        allowed.update((0x2a67,0x2a68)) # Spread-orb selector; original opening handler/table preserved.
        # Combat challenge: compact bonus states, conditional initializer hook,
        # and relocation of the borrowed sound35 constant. Shared route/score
        # tables and regular stage handlers remain byte-for-byte guarded.
        allowed.update(range(0x0b71,0x0cf7))
        allowed.update(range(0x0cf7,0x0d42))
        allowed.update(range(0x0e69,0x0e6f))
        allowed.update(range(0x4f11,0x4f16))
        allowed.update(range(0x3581,0x35ca))
        allowed.update((0x5c83,0x5c84))
        allowed.update(range(0x5c9a,0x5ca6))
        allowed.update((0x5f51,0x5f52))
        # Three-warps stage adapters and in-place vector/formation changes.
        allowed.add(0x0df3)
        allowed.update(range(0x4f16,0x4f6f))
        allowed.update(range(0x5152,0x5212))
        # Packed launch records, continue hooks, initials and sound operand.
        for start, size in ((0x166d,25),
                            (0x20d2,31),
                            (0x2154,28),
                            (0x3023,31),
                            (0x4446,31),
                            (0x5212,62),
                            (0x526f,56),
                            (0x52cc,31),
                            (0x5329,112),
                            (0x5409,31),
                            (0x5466,56),
                            (0x54ba,62),
                            (0x5536,28),
                            (0x556e,28),
                            (0x55a6,62),
                            (0x5622,56),
                            (0x5676,90),
                            (0x998,5),
                            (0x4255,37),
                            (0x5c72,3),
                            (0x5da5,2),
                            (0xa1a,204),
                            (0xaed,22)):
            allowed.update(range(start,start+size))
        for address in (0x089a,0x08ad,0x2abd,0x3179,0x3551,0x38c9,0x38d6,0x4b68,0x4d27):allowed.update(range(address,address+3))
        # Only the initial absolute stage selects the intro. Phase 0 stays $26.
        self.assertEqual(game[0x089f:0x08a1], bytes.fromhex('b65d'))
        self.assertEqual(game[0x08a5:0x08a7], bytes.fromhex('bc5d'))
        allowed.add(0x08a1)
        allowed.update((0x25af,0x25b0)) # Raw caption-color phase; same timing and protected sum.
        allowed.update(range(0x091a,0x0922)) # Saturated stage-death marker, same native life decrement.
        # Random entry/warnings: two equivalent counted shadow-copy blocks,
        # batch initialization/NMI-tail hooks, and unreachable old launch data.
        # The new feature's structural and executable tests guard these spans.
        allowed.update(range(0x0253,0x04ab))
        self.assertEqual(game[0x433:0x438],bytes.fromhex('1459210099'))
        # Early input capture, player scheduling, and the two initial angular deltas.
        for lo,hi in ((0x244,0x26f),(0x1f30,0x1faf),(0x1fc7,0x1fc9),(0x1fcc,0x1fce),(0x2008,0x204a),
                      (0x119,0x172),(0x4ab,0x4e7),(0x08bf,0x08c5),(0x2561,0x256d),
                      (0x2e16,0x2e1c),(0x19c7,0x19c9),(0x19f5,0x19f7)):
            allowed.update(range(lo,hi))
        allowed.update(range(0x1540,0x154c))
        allowed.update(range(0x1550,0x155f))
        allowed.update((0x2e37,0x4067)) # Expected sum and its overlapping XOR, original loops/failure paths.
        allowed.update(range(0x004f,0x0060)) # NMI-only queue helper;0060-based native XOR is untouched.
        allowed.update(range(0x355e,0x3562))
        allowed.update(range(0x367a,0x367d))
        allowed.update(range(0x3658,0x365c))
        allowed.update(range(0x5399,0x5409))
        allowed.update(range(0x570e,0x577e))
        allowed.update(range(0x0f40,0x0f4c))
        allowed.update((0x2fd0,0x2fd1))
        allowed.update((0x40d8,0x40d9,0x40e2,0x40e3))
        allowed.update(range(0x398b,0x39a2))
        allowed.update((0x40ce,0x5794,0x5795))
        self.assertEqual(game[0x3990:0x39a2],bytes.fromhex('d08601dc7fee6dee479d0f833739ee9d0f9e'))
        self.assertEqual(game[0x5110:0x5117],base[0x398b:0x3992])
        allowed.update(range(0x57e9,0x57ec))
        allowed.update(range(0x5c1f,0x5c22))
        allowed.update(range(0x26be,0x26c1))
        allowed.update(range(0x1136,0x114f))
        allowed.update(range(0x3346,0x3362))
        allowed.update(range(0x4abb,0x4ada))
        # Whole launch records proved equivalent by the source catalog's pure
        # rotation/reflection transform; native route bytes remain unchanged.
        for a,z in ((0x5250,0x526f),(0x52a7,0x52c3),(0x52eb,0x5329),
                    (0x5428,0x5466),(0x549e,0x54ba),(0x54f8,0x5536),
                    (0x5552,0x556e),(0x558a,0x55a6),(0x55e4,0x5622),
                    (0x565a,0x5676),(0x56d0,0x570e)):
            allowed.update(range(a,z))
        self.assertEqual(game[0x5fb2:],base[0x5fb2:])
        self.assertEqual(game[0x2c37:0x2c55],base[0x2c37:0x2c55])
        # Source-built original credit flash/text/borrowers and native stage advancement stay exact.
        self.assertEqual(game[0xcb6:0xcf7],base[0xcb6:0xcda]+b"\x2d"+base[0xcdb:0xcf7])
        allowed.add(0xcda)  # Move the initials prompt above the new headings.
        allowed.update(range(0x1073,0x108a))
        allowed.update(range(0x4d0f,0x4d22))  # Planet block copy and HUD ship records.
        # Cycle adapter and arrival-triggered caption erase. Both flights use the same two-tick helper.
        self.assertEqual(game[0x0b71:0x0b7a],base[0x0b71:0x0b7a])
        self.assertEqual(game[0x0b7a:0x0b7d],bytes.fromhex('cd3f4f'))
        self.assertEqual(game[0x0b7d:0x0b87],base[0x0b7d:0x0b87])
        from capacity import addresses
        split = addresses()['TUNE_SPLIT_AIM']
        wait = 0x0b9a - 4*split
        self.assertEqual(int.from_bytes(game[0x084c:0x084e], 'little'), wait)
        allowed.add(0x084c)
        self.assertEqual(game[0x0b87:wait-14],bytes(5-4*split))
        self.assertEqual(game[wait-14:wait],base[0x0b8c:0x0b9a])
        # State 16 shares the approach's JP 080B. It must follow its relocation.
        self.assertEqual(game[0xbe7], 0x18)
        target = 0xbe9 + int.from_bytes(game[0xbe8:0xbe9], 'little', signed=True)
        self.assertEqual(target, wait-3)
        self.assertEqual(game[target:target+3], bytes.fromhex('c30b08'))
        self.assertEqual(game[0x1662:0x166d],bytes.fromhex('0a87060fee6d938383839e'))
        self.assertEqual(game[wait+3:wait+6],game[0x0d9a:0x0d9d])
        allowed.add(0x0d9b)
        allowed.update(range(0x1bcf,0x1be0))
        self.assertEqual(game[0x0e69:0x0e6f],bytes.fromhex('cd5251cd9e5d'))
        allowed.update(range(0x09ca,0x09ce))
        allowed.update(range(0x301d,0x3023))
        # Exact native background outputs, reduced stack/lookup work.
        allowed.update(range(0x23b0,0x241b))
        allowed.update(range(0x30db,0x311b))
        allowed.update(range(0x32c6,0x32cf))
        allowed.update(range(0x3254,0x3257))
        allowed.update(range(0x3544,0x3548))
        allowed.update(range(0x35ca,0x35d4))
        allowed.update(range(0x36c9,0x36cb))
        allowed.update(range(0x36ff,0x3760))  # Shared parked restore and shrinking pool.
        self.assertEqual(game[0xe8d:0xe90],bytes.fromhex('cdd341'))
        allowed.update(range(0xe8d,0xe90))  # Bonus setup uses the same profile call as combat.
        allowed.update(range(0x4c61,0x4c6d))  # Lower the footer on initials only.
        allowed.update(range(0x37b9,0x37e9))
        allowed.update(range(0x37f3,0x37f6))
        allowed.update(range(0x39f7,0x3a37))
        allowed.update(range(0x4171,0x4174))
        allowed.update(range(0x44a2,0x44c6))
        allowed.update(range(0x4ebf,0x4ec2))
        allowed.update(range(0x4ec5,0x4ec8))
        allowed.update(range(0x4f70,0x4faf))
        allowed.update(range(0x4fd2,0x5152))
        # The name no longer starts with a blank. Keep the same cleanup
        # instruction and 4C6D sum, changing only the operand of LD A,(nn).
        self.assertEqual(game[0x0d42:0x0d9a],
                         base[0x0d42:0x0d4b]+bytes.fromhex('1603cd241f')+
                         base[0x0d50:0x0d57]+bytes.fromhex('670e')+base[0x0d59:0x0d5f]+
                         bytes.fromhex('119286060912e73a670e10f9c3713b')+base[0x0d6e:0x0d9a])
        self.assertEqual(game[0x0e67],base[0x4134])
        self.assertEqual(game[0x0e67],0x83)
        allowed.update(range(0x0d4b,0x0d50))  # Two bonus rows, same native cleanup continuation.
        allowed.update((0x0d57,0x0d58))
        allowed.update(range(0xd5f,0xd6b))
        # The two sets of caption IDs share names. Former duplicate
        # records hold the decoder and prefix. Check their exact boundaries.
        self.assertEqual(game[0x40f2:0x40fe],base[0x40e6:0x40f2])
        self.assertEqual(game[0x4ae9:0x4af4],bytes.fromhex('9db18339b183397f0f839e'))
        for lo,hi in ((0x07e4,0x07ef),(0x381c,0x3831),(0x40f2,0x40fe)):
            allowed.update(range(lo,hi))
        for text_id in range(0x20,0x2f):
            offset=0x40a6+text_id*2
            start=int.from_bytes(base[offset:offset+2],'little')
            end=base.index(0x9e,start+3)+1
            if text_id>=0x2c:
                self.assertEqual(game[start+2:end],base[start+2:end])
                self.assertEqual(int.from_bytes(game[start:start+2],'little'),
                                 0x8714 if text_id==0x2e else 0x8734)
            elif text_id<0x26:
                self.assertEqual(game[start:start+2],bytes.fromhex('0a87'))
                self.assertEqual(game[start+2],base[start+2])
                self.assertEqual(game[start+3:game.index(0x9e,start+3)].rstrip(b'\x83'),
                                 {0x20:bytes.fromhex('3a0ffa39f5470f'),  # MEPTUNE
                                  0x23:bytes.fromhex('a7f5fa48390f6d'),  # YUPITER
                                  0x25:bytes.fromhex('0fee6d93')}.get(text_id,base[start+3:end-1].strip(b'\x83')))
            allowed.update(range(start,end))
        self.assertEqual(game[0x0d9a:0x0d9d],bytes.fromhex('cdd81b'))
        self.assertEqual(game[0x0d9d:0x0da2],base[0x0d9d:0x0da2])
        self.assertEqual(game[0x0da2:0x0da5],bytes.fromhex('cd3951'))
        # After object cleanup this call saves the empty parked ring.
        # Nova reads two consecutive bytes per iteration. The store, final
        # subtraction, conditional reset and return keep their native addresses.
        self.assertEqual(game[0x0da5:0x0da8], base[0x0da5:0x0da8])
        self.assertEqual(game[0x0da8:0x0db4], bytes.fromhex('210005af0640862c862c10fa'))
        self.assertEqual(game[0x0db4:0x0dcc],
                         base[0x0db4:0x0dc4] + bytes.fromhex('cde309') + base[0x0dc7:0x0dcc])
        allowed.update(range(0x0da8,0x0db4))
        # Reset only the planet cycle before joining the saturating rank increment.
        self.assertEqual(game[0x0dd7:0x0ddb],bytes.fromhex('36001817'))
        allowed.update(range(0x0dcc,0x0df2))
        # Pin the three values the native consumers borrowed from that span.
        for pc, source in ((0x4e27,0x0dd4), (0x5d10,0x0de1), (0x5d2d,0x0dd6)):
            self.assertEqual(game[pc:pc+3], bytes((0x3e, base[source], 0)))
            allowed.update(range(pc,pc+3))
        allowed.add(0x0dc5)
        allowed.update(range(0x0da2,0x0da5))
        self.assertEqual(game[0x0df3],0)
        self.assertEqual(game[0x0df4:0x0e11],base[0x0df4:0x0e11])
        self.assertEqual(game[0x0e11:0x0e14],base[0x0e11:0x0e14])
        self.assertEqual(game[0x0e14:0x0e2c],base[0x0e14:0x0e2c])
        self.assertEqual(game[0x0e2c:0x0e2f],bytes.fromhex('cd7c51'))
        # PROG_EARLY_PREP prepares the entry vectors before READY.
        self.assertEqual(game[0x0e2f:0x0e43],bytes.fromhex('cdd341') + base[0x0e32:0x0e43])
        allowed.update(range(0x0e2f,0x0e32))
        self.assertEqual(game[0x38ae:0x38b1],base[0x38ae:0x38b1])
        allowed.update(range(0x0e2c,0x0e2f))
        allowed.update(range(0x0e11,0x0e14))
        self.assertEqual(game[0x413d:0x416d],base[0x413d:0x416d])
        self.assertEqual(game[0x5faf],0x3a)
        self.assertEqual(game[0x5fb1:0x5fb4],bytes.fromhex('003e5a'))
        # Requested formation bonus: independent961E, death reset and bounded queue.
        allowed.update(range(0x0917,0x091a))
        allowed.update(range(0x2a8d,0x2aaf))
        allowed.update(range(0x2abd,0x2adf))
        # The comparison below protects code outside the reviewed Nova
        # routines. Also run the feature guards on this exact assembled image.
        import project,progression
        self.assertEqual(game,b''.join(self.chips[f'gyrussk.{n}'] for n in (1,2,3)))
        project.structural(self.chips,self.manifest)

        # Life accounting, turn handoff, game-over erase and new-game reset.
        for lo,hi in ((0x0923,0x0953),(0x09a1,0x09a3),(0x0b4c,0x0b4f),
                      (0x1567,0x1574),(0x161f,0x1662),(0x4bf3,0x4c00),(0x59bd,0x59c0),
                      (0x0810,0x0828),(0x1e32,0x1e4a),(0x25db,0x25f3),(0x47fe,0x4816),
                      (0x2115,0x2119),(0x42dc,0x4338),
                      (0x4c58,0x4c5a),(0x5f59,0x5f5b),(0x5f5e,0x5f73)):
            allowed.update(range(lo,hi))
        # $0ECB also clears relocated shots on a coin during the demo.
        self.assertEqual(game[0x0ef0:0x0ef6],bytes.fromhex('cd689b210090'))
        allowed.update(range(0x0ef0,0x0ef6))
        # Display copy, adaptive stars, extra actors, parked saves and cleanup.
        for lo,hi in ((0x04e7,0x04ea),(0x08b4,0x08b6),(0x08c6,0x08c8),
                      (0x08e3,0x08f8),(0x09d2,0x09fa),(0x0e43,0x0e69),
                      (0x1b6a,0x1b73),(0x20f1,0x2115),(0x2339,0x23b0),
                      (0x3af2,0x3b1f)):
            allowed.update(range(lo,hi))
        # Projectile update, private records, body and swept-shot collision.
        for lo,hi in ((0x2065,0x2067),(0x2124,0x214a),(0x219b,0x219d),
                      (0x21a5,0x21b2),(0x21f4,0x2203),(0x5939,0x593b),
                      (0x5943,0x599d),(0x5ae7,0x5b79),
                      (0x5bc4,0x5bea)):
            allowed.update(range(lo,hi))
        allowed.update((0x21b9,0x5933))
        for address in (0x5a10,0x5a36,0x5a5c):
            allowed.update((address,address+1))
        # Launch spacing, fire schedule, movement clocks and return paths.
        for lo,hi in ((0x1ea0,0x1f30),(0x253d,0x2540),(0x2622,0x2628),
                      (0x267d,0x2683),(0x275b,0x280a),(0x2b57,0x2b59),
                      (0x3159,0x3179),(0x32b3,0x32b6),(0x32d0,0x32d2),
                      (0x32d5,0x32e2),(0x4905,0x4911)):
            allowed.update(range(lo,hi))
        allowed.add(0x2526)
        for address,value in progression.REGULAR_FIRE_FIELDS.items():
            self.assertEqual(game[address],value)
            allowed.add(address)
        # State 19, results exit, rank wait, trip HUD and compact pose bands.
        # Independently decode all poses, including the alternate headers.
        from capacity import verify_heading_rows
        verify_heading_rows(game)
        for lo,hi in ((0x856,0x858),(0xd6b,0xd6e),(0x13c3,0x13c5),
                      (0x4292,0x42a3),(0x4e41,0x4e44),(0x31e1,0x3201),
                      (0x3b51,0x3c41),(0x3d19,0x3d31),(0x3e81,0x4000)):
            allowed.update(range(lo,hi))
        # Paired art rows, heading offsets, vector math and shot caches.
        allowed.update((0x31e1,0x3b51))
        allowed.update(range(0x31f5,0x3200,2))
        allowed.update(range(0x3b65,0x3b70,2))
        allowed.update(range(0x3b76,0x3b81,2))
        allowed.update(range(0x3c41,0x3d19))
        allowed.update(range(0x3d49,0x3dc1))
        # Green armor, folded poses, ID creation and volley score gates.
        for lo,hi in ((0x3dc1,0x3e81),(0x31e3,0x31eb),(0x3b53,0x3b5b),
                      (0x356b,0x356e),(0x3677,0x367a),(0x5bad,0x5bb9)):
            allowed.update(range(lo,hi))
        # Shared volley tests and armor sound hooks.
        allowed.update(range(0x5a04,0x5ae6))
        allowed.update(range(0x5c22,0x5c25))
        allowed.update(range(0x5c29,0x5c2c))
        # Dedicated asteroid, beam timing/art and hyperspace music stop.
        for lo,hi in ((0x09bc,0x09be),(0x4527,0x4540),(0x4543,0x4545),
                      (0x4547,0x4549),(0x454d,0x4573),(0x457e,0x4580),
                      (0x4582,0x4584),(0x45a3,0x45e0),(0x45fa,0x45fd),
                      (0x4852,0x4855),(0x4864,0x4869),(0x488f,0x4894),
                      (0x4900,0x4905),(0x495d,0x49a4),(0x4a04,0x4a07),
                      (0x4a9e,0x4aa4),(0x4b1c,0x4b44),(0x5ced,0x5cef),
                      (0x5dd5,0x5dd7)):
            allowed.update(range(lo,hi))
        # Keep native paths under comparison unless the workbook actually
        # selects their accelerated implementations.
        if progression.movement_policy()=='formation':
            for lo,hi in ((0x119f,0x11b8),(0x191f,0x1940),(0x26ef,0x2735),(0x466b,0x4683)):
                allowed.update(range(lo,hi))
        if progression.fast_chance():
            allowed.update((0x2979,0x297a))
        if progression.fast_independent():
            for lo,hi in ((0x2628,0x2644),(0x2661,0x267a),(0x4641,0x4644),
                          (0x4713,0x474f),(0x478f,0x47c0),(0x4edb,0x4ef6)):
                allowed.update(range(lo,hi))
        self.assertEqual({i for i,(a,b) in enumerate(zip(base,game))if a!=b}-allowed,set())
        self.assertEqual((game[0]+sum(game))&255,0)
        xor=0
        for value in game[0x100:0x200]:xor^=value
        self.assertEqual(xor,0xa9)


if __name__=='__main__':unittest.main()
