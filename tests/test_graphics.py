"""Independent asymmetric bit tests for the physical graphics layout."""
import sys
from pathlib import Path
import unittest

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from export_graphics import sprite, tile


class GraphicsTests(unittest.TestCase):
    def test_sprite_planes_and_interleaved_banks(self):
        for offset,byte,pen in ((0x4000,0x08,8),(0x4000,0x80,4),(0,0x08,2),(0,0x80,1)):
            raw=bytearray(0x8000);raw[offset]=byte
            pixels=sprite(raw,0,0)
            self.assertEqual(pixels[0][0],pen)
            self.assertEqual(sum(p!=0 for row in pixels for p in row),1)
            self.assertFalse(any(p for row in sprite(raw,1,0) for p in row))
        raw=bytearray(0x8000);raw[16]=0x80
        self.assertEqual(sprite(raw,1,0)[0][0],1)
        self.assertEqual(sprite(raw,0,0)[0][0],0)

    def test_sprite_code_stride_and_lower_rows(self):
        raw=bytearray(0x8000);raw[64+32]=0x80
        pixels=sprite(raw,0,1)
        self.assertEqual(pixels[8][0],1)
        self.assertEqual(sum(p!=0 for row in pixels for p in row),1)

    def test_tile_planes_and_right_half(self):
        raw=bytearray(8192);raw[0]=0x08;raw[8]=0x80
        pixels=tile(raw,0)
        self.assertEqual(pixels[0][0],2)
        self.assertEqual(pixels[0][4],1)
        self.assertEqual(sum(p!=0 for row in pixels for p in row),2)


if __name__=='__main__':unittest.main()
