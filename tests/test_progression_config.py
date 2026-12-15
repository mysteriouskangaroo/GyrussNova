"""Source configuration, loop boundaries and invalid-capacity guards."""
import copy
import json
import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
import progression as p

class ProgressionTests(unittest.TestCase):
    def setUp(self):
        self.document=json.loads(p.CONFIG.read_text())

    def test_every_native_board_selects_the_documented_loop(self):
        for i,row in enumerate(self.document['loops']):
            row.update(formation_vector=str((160,170,180)[i%3]),
                       enemy_vector=str((180,160,170)[i%3]),
                       enemy_fire_percent=(100,120,160)[i%3])
        values=p.encode(self.document)
        for board in range(1,257):
            self.assertEqual(p.profile_for_board(board,self.document),values[(board-1)//24])
        for board in (0,257):
            with self.assertRaises(ValueError):p.profile_for_board(board,self.document)

    def test_unsupported_values_and_capacity_are_rejected(self):
        for key,value in (('formation_vector','200'),('enemy_vector',170),('enemy_fire_percent',125),('loop',2),('bonus_speed_percent',25),('bonus_launch_spacing_percent',110)):
            d=copy.deepcopy(self.document);d['loops'][0][key]=value
            with self.assertRaises(ValueError):p.encode(d)
        self.document['loops'].pop()
        with self.assertRaises(ValueError):p.encode(self.document)

    def test_bonus_timing_is_independent_and_loop_one_is_stock(self):
        self.assertEqual(p.encode(self.document)[0] & 0xc0, 0)
        self.assertTrue(all(value & 0xc0 == 0xc0 for value in p.encode(self.document)[1:]))
        for speed in (0,50):
            for spacing in (100,125):
                self.document['loops'][0].update(bonus_speed_percent=speed,bonus_launch_spacing_percent=spacing)
                self.assertEqual(p.encode(self.document)[0] & 0xc0,
                                 (0x40 if speed else 0) | (0x80 if spacing==125 else 0))

    def test_native_presets_encode_no_override(self):
        for row in self.document['loops']:
            row.update(formation_vector='native',enemy_vector='native',enemy_fire_percent=100,bonus_speed_percent=0,bonus_launch_spacing_percent=100)
        self.assertEqual(p.encode(self.document),bytes(11))

if __name__=='__main__':unittest.main()
