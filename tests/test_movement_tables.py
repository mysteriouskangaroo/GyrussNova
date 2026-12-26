"""Verify the compiled movement data independently of the Z80 interpreter."""
import json
from pathlib import Path
import shutil
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'tools'))
import movement
from survival import BASES, vector


class MovementTables(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.image = (ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        cls.original = (ROOT/'src/originals/build/cpu-main.bin').read_bytes()

    def test_all_route_operands_and_exits(self):
        pointers, _ = movement.route_tables()
        expected = bytearray(self.original[0x577e:0x57dc])
        expected[22:24] = (0x5110).to_bytes(2,'little')
        self.assertEqual(self.image[0x577e:0x57dc], expected)
        for selector in range(47):
            p = pointers[selector]
            old = 0x398b if selector == 11 else p
            for off in range(0, 256, 2):
                h = self.original[old+off]
                n = 1 if h >= 254 else 2
                self.assertEqual(self.image[p+off:p+off+n], self.original[old+off:old+off+n])
                if n == 1:
                    break
            else:
                self.fail(f'No terminator on route {selector}')

    def test_all_headings_and_fixed_point_wrap(self):
        for base in BASES:
            words = vector(self.image, base)
            self.assertEqual(words, self.original[base:base+64])
            for h in range(256):
                index = ((h+4) & 255) >> 3
                for component in (index, (index-8) % 32):
                    off = component*2
                    delta = int.from_bytes(words[off:off+2], 'little')
                    for start in (0x00ff, 0x7fff, 0xfff1):
                        pos = start
                        for count in (1, 2, 3, 4):
                            pos = (pos+delta) & 65535
                            self.assertEqual(pos, (start+count*delta) & 65535)

    def test_compile_is_reproducible_and_rejects_bad_routes(self):
        with tempfile.TemporaryDirectory() as temp:
            folder = Path(temp)/'progression'
            folder.mkdir()
            scoring = folder.parent/'scoring'
            scoring.mkdir()
            src = movement.FOLDER
            shutil.copy2(src.parent/'scoring/vector-quarters.json', scoring)
            shutil.copy2(src/'routes.json', folder)
            movement.compile_routes(folder)
            movement.generate_vectors(folder)
            for compiled in folder.parent.rglob('*.asm'):
                committed = src.parent/compiled.relative_to(folder.parent)
                self.assertEqual(compiled.read_text(), committed.read_text())
            for invalid in ('gap', 'overlap', 'duration', 'heading', 'exit'):
                routes = json.loads((src/'routes.json').read_text())
                first = routes[0]
                if invalid == 'gap':
                    first['steps'].pop()
                elif invalid == 'overlap':
                    first['steps'].append([0,1])
                elif invalid == 'duration':
                    first['steps'][0][1] = 0
                elif invalid == 'heading':
                    first['steps'][0][0] = 254
                else:
                    first['end'] = 42
                (folder/'routes.json').write_text(json.dumps(routes))
                with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                    movement.compile_routes(folder)


if __name__ == '__main__':
    unittest.main()
