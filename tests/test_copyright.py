"""Source-built checks for native glyph aliases and the borrowed blank constant."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class CopyrightTests(unittest.TestCase):
    def test_title_draw_guard_and_unused_profile_tail_compensation(self):
        import sys,json
        sys.path.insert(0,str(ROOT/'tools'))
        import project
        game=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        self.assertEqual(sum(game[0x40a0:0x41a0])&255,0x1b)
        self.assertEqual(game[0x057f:0x058f],project.TITLE_DRAW_SUM_ROUTINE)
        # Changing the unused tail byte reproduces the missing-logo cause.
        manifest=json.loads((ROOT/'src/gyruss-nova/asm/manifest.json').read_text())
        chips={c['name']:(ROOT/'src/gyruss-nova/build/chips'/c['name']).read_bytes()for c in manifest['chips']}
        damaged=bytearray(chips['gyrussk.3']);damaged[0x12d]^=1;chips['gyrussk.3']=bytes(damaged)
        with self.assertRaisesRegex(ValueError,'057F'):
            project.structural(chips,manifest)

    def test_native_aliases_preserve_the_exact_glyph_storage(self):
        graphics = (ROOT/'src/gyruss-nova/build/chips/gyrussk.4').read_bytes()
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
        self.assertEqual(game[0x1ff3:0x2008],base[0x1ff3:0x2008])
        self.assertEqual(sum(game[0x1556:0x15d6])&255,0x6c)
        self.assertEqual(game[0x0500:0x05f4],base[0x0500:0x05f4])
        self.assertEqual(game[0x05f4:0x05f7],bytes.fromhex('c3a153'))
        self.assertEqual(game[0x05f7:0x0685],base[0x05f7:0x0685])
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
        # Three-warps stage adapters and in-place vector/formation changes.
        allowed.add(0x0df3)
        allowed.update(range(0x4f16,0x4f6f))
        allowed.update(range(0x5152,0x5212))
        for address in (0x089a,0x08ad,0x2abd,0x3179,0x3551,0x38c9,0x38d6,0x4b68,0x4d27):allowed.update(range(address,address+3))
        allowed.add(0x08a1) # Music uses raw phase; opening intro moves to3-warps Neptune.
        allowed.update((0x25af,0x25b0)) # Raw caption-color phase; same timing and protected sum.
        allowed.update(range(0x091a,0x0922)) # Saturated stage-death marker, same native life decrement.
        # Random entry/warnings: two equivalent counted shadow-copy blocks,
        # batch initialization/NMI-tail hooks, and unreachable old launch data.
        # The new feature's structural and executable tests guard these spans.
        allowed.update(range(0x0253,0x0433))
        allowed.update(range(0x0439,0x04ab))
        allowed.update(range(0x1540,0x154c))
        allowed.update(range(0x1550,0x155f))
        allowed.update((0x2e37,0x4067)) # Expected sum and its overlapping XOR, original loops/failure paths.
        allowed.update(range(0x004f,0x0060)) # NMI-only queue helper;0060-based native XOR is untouched.
        allowed.update(range(0x355e,0x3562))
        allowed.update(range(0x367a,0x367d))
        allowed.update(range(0x3658,0x365c))
        allowed.update(range(0x5399,0x5409))
        allowed.update(range(0x570e,0x577e))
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
        self.assertEqual(game[0xcb6:0xcf7],base[0xcb6:0xcf7])
        # Intentional cycle adapter only; native approach geometry/music body remains.
        self.assertEqual(game[0x0b71:0x0b7a],base[0x0b71:0x0b7a])
        self.assertEqual(game[0x0b7a:0x0b7d],bytes.fromhex('cd3f4f'))
        self.assertEqual(game[0x0b7d:0x0b9a],base[0x0b7d:0x0b9a])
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
        allowed.update(range(0x37b9,0x37e9))
        allowed.update(range(0x37f3,0x37f6))
        allowed.update(range(0x39f7,0x3a37))
        allowed.update(range(0x4171,0x4174))
        allowed.update(range(0x44a2,0x44c6))
        allowed.update(range(0x4ebf,0x4ec2))
        allowed.update(range(0x4ec5,0x4ec8))
        allowed.update(range(0x4f70,0x4faf))
        allowed.update(range(0x4fd2,0x5152))
        self.assertEqual(game[0x0d42:0x0da2],base[0x0d42:0x0da2])
        self.assertEqual(game[0x0da2:0x0da5],bytes.fromhex('cd3951'))
        self.assertEqual(game[0x0da5:0x0df3],base[0x0da5:0x0df3])
        allowed.update(range(0x0da2,0x0da5))
        self.assertEqual(game[0x0df3],0)
        self.assertEqual(game[0x0df4:0x0e11],base[0x0df4:0x0e11])
        self.assertEqual(game[0x0e11:0x0e14],base[0x0e11:0x0e14])
        self.assertEqual(game[0x0e14:0x0e2c],base[0x0e14:0x0e2c])
        self.assertEqual(game[0x0e2c:0x0e2f],bytes.fromhex('cd7c51'))
        self.assertEqual(game[0x0e2f:0x0e43],base[0x0e2f:0x0e43])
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
        self.assertEqual({i for i,(a,b) in enumerate(zip(base,game))if a!=b}-allowed,set())
        self.assertEqual((game[0]+sum(game))&255,0)
        xor=0
        for value in game[0x100:0x200]:xor^=value
        self.assertEqual(xor,0xa9)


if __name__=='__main__':unittest.main()
