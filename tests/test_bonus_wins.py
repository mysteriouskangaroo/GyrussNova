"""Workbook validation and physical ROM layout, independent of emulator tests."""
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
import unittest

from openpyxl import Workbook

ROOT = Path(__file__).resolve().parents[1]


class BonusWinsTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        sys.path.insert(0, str(ROOT / 'tools'))
        cls.addClassCleanup(sys.path.pop, 0)
        import bonus_wins
        cls.compiler = bonus_wins

    def test_format_and_limits(self):
        lines = self.compiler.lines
        self.assertEqual(lines("Ain't no way!"), ("AIN'T NO WAY!", ''))
        self.assertEqual(lines("All your Earf are belong to you!"),
                         ("ALL YOUR EARF ARE", "BELONG TO YOU!"))
        self.assertEqual(lines('a'*24 + ' ' + 'b'*24), ('A'*24, 'B'*24))
        for text in ('', None, 'a'*25, 'hi?', 'a'*24 + ' ' + 'b'*25):
            with self.subTest(text=text), self.assertRaises(ValueError):
                lines(text)

    def test_keys_and_order(self):
        with TemporaryDirectory() as folder:
            path = Path(folder) / 'bonus.xlsx'
            book = Workbook()
            sheet = book.active
            for trip in range(4, 0, -1):
                for planet in reversed(self.compiler.PLANETS):
                    sheet.append([planet, trip, planet + '!'*trip])
            book.save(path)
            wins = self.compiler.messages(path)
            self.assertEqual(wins[0], ('MEPTUNE!', ''))
            self.assertEqual(wins[-1], ('EARF!!!!', ''))
            sheet.delete_rows(24)
            book.save(path)
            with self.assertRaisesRegex(ValueError, 'missing'):
                self.compiler.messages(path)
            sheet.append(['Earf', 4, 'duplicate'])
            book.save(path)
            with self.assertRaisesRegex(ValueError, 'duplicate'):
                self.compiler.messages(path)

    def test_assembled_messages_match_native_font(self):
        out = ROOT / 'src/gyruss-nova/build/chips'
        sub = (out / 'gyrussk.9').read_bytes()
        main3 = (out / 'gyrussk.3').read_bytes()
        tiles = (out / 'gyrussk.4').read_bytes()
        def mask(code):
            return bytes(((x >> 4) | (x & 15)) for x in tiles[16*code:16*code+16])
        for i, pair in enumerate(self.compiler.messages()):
            for n, text in enumerate(pair):
                start = 0x900 + 64*i + 28*n
                self.assertEqual(sub[start:start+3], bytes([0x6e + 2*n, 0x87, 1]))
                data = sub[start+3:start+28]
                self.assertIn(0x9e, data)
                actual = data.split(b'\x9e', 1)[0]
                expected = text.center(24) if text else ''
                self.assertEqual(len(actual), len(expected))
                for code, ch in zip(actual, expected):
                    if ch.isalpha():
                        self.assertEqual(mask(code), mask(main3[0xddc+ord(ch)-65]), ch)
                    else:
                        self.assertEqual(code, {' ': 0x83, '!': 0x67, "'": 0xd9}[ch])
