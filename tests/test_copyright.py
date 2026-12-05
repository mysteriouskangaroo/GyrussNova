"""Source-built checks for native glyph aliases and the borrowed blank constant."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]


class CopyrightTests(unittest.TestCase):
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
        self.assertEqual(game[0x0500:0x0700],base[0x0500:0x0700])
        self.assertEqual(game[0x4000:],base[0x4000:])
        self.assertTrue({i for i,(a,b) in enumerate(zip(base,game))if a!=b}<=allowed)
        self.assertEqual((game[0]+sum(game))&255,0)
        xor=0
        for value in game[0x100:0x200]:xor^=value
        self.assertEqual(xor,0xa9)


if __name__=='__main__':unittest.main()
