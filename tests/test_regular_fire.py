"""Keep all native parameter fields except the three explicit no-fire caps."""
import sys
from pathlib import Path
import unittest
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from progression import REGULAR_FIRE_ALLOWANCES

class RegularFireTests(unittest.TestCase):
    def test_every_parameter_phase_can_fire_without_changing_other_parameters(self):
        native=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
        nova=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        quiet=set()
        for row in range(19):
            for phase in range(3):
                original=int.from_bytes(native[0x41df+row*6+phase*2:0x41e1+row*6+phase*2],'little')
                target=int.from_bytes(nova[0x41df+row*4+min(phase,1)*2:0x41e1+row*4+min(phase,1)*2],'little')
                expected=bytearray(native[original:original+15])
                if expected[6]==0:
                    quiet.add(target+6)
                    expected[6]=REGULAR_FIRE_ALLOWANCES[target+6]
                with self.subTest(row=row,phase=phase):
                    self.assertEqual(nova[target:target+15],expected)
                    self.assertGreater(nova[target+6],0)
        self.assertEqual(quiet,set(REGULAR_FIRE_ALLOWANCES))

if __name__=='__main__':unittest.main()
