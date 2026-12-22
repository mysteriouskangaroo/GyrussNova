"""Allocation and integrity guards for the requested formation bonus change."""
import json
from pathlib import Path
import sys
import unittest

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from export_graphics import sprite
from progressive_bonus import NEW_GLYPHS, compiled_sprites, original_sprite_source, audit_native_art


class ProgressiveBonusTests(unittest.TestCase):
    def test_only_four_native_sized_sprite_views_change(self):
        before=original_sprite_source();after,masks=compiled_sprites()
        self.assertEqual(len(masks),256)
        for bank in (0,1):
            for code in range(256):
                old=sprite(before,bank,code);new=sprite(after,bank,code)
                reserved=code<128 and code*2+bank in NEW_GLYPHS
                if reserved:
                    self.assertTrue(any(v for row in new for v in row))
                    self.assertFalse(any(v for row in old for v in row))
                else:
                    self.assertEqual(old,new,(bank,code))

    def test_native_bounded_art_generators_do_not_use_reserved_views(self):
        result=audit_native_art((ROOT/'src/originals/build/cpu-main.bin').read_bytes())
        self.assertFalse(result['conflicts'])
        self.assertGreater(result['enumerated_views'],400)

    def test_bad_reset_and_award_table_cannot_pass_structural_checks(self):
        import project
        asm=ROOT/'src/gyruss-nova/asm';out=ROOT/'src/gyruss-nova/build'
        manifest=json.loads((asm/'manifest.json').read_text())
        chips={c['name']:(out/'chips'/c['name']).read_bytes()for c in manifest['chips']}
        for address in (0x0917,0x0c42,0x0d1a,0x0dcc,0x165d,0x2a95,0x2a9d,0x2aa6,0x2abd,0x2ac5,0x2ac9,0x2ad6):
            name='gyrussk.1'if address<0x2000 else'gyrussk.2'
            damaged=dict(chips);b=bytearray(damaged[name]);b[address%8192]^=1;damaged[name]=bytes(b)
            with self.assertRaises(ValueError):project.structural(damaged,manifest)


if __name__=='__main__':unittest.main()
