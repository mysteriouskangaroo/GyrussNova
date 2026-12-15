"""Native tile capacity, reserved blank and source-pixel orientation."""
import sys,json,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools'))
from title_logo import compile_logo,CONFIG
from export_graphics import tile

class TitleLogoTests(unittest.TestCase):
 def test_combined_wordmark_fits_native_map_and_round_trips_every_pixel(self):
  table,glyphs=compile_logo();self.assertEqual(len(table),196)
  self.assertLessEqual(len(glyphs),143);self.assertNotIn(0x83,glyphs);self.assertNotIn(0x2f,glyphs)
  doc=json.loads(CONFIG.read_text());pixels=doc['pixels']
  for col in range(28):
   for row in range(7):
    code=table[col*7+row];raw=glyphs.get(code,bytes(16))
    decoded=tile(raw+bytes(8192-16),0)
    actual=[''.join(str(decoded[7-x][y])for x in range(8))for y in range(8)]
    x=(27-col)*8;y=row*8
    self.assertEqual(actual,[line[x:x+8]for line in pixels[y:y+8]])
