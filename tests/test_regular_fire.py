"""Guard the six tuned fields and check progression at each cabinet setting."""
import sys
from pathlib import Path
import unittest
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from progression import REGULAR_FIRE_ALLOWANCES, REGULAR_FIRE_WINDOWS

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
                for address,value in REGULAR_FIRE_WINDOWS.items():
                    if target<=address<target+15:
                        expected[address-target]=value
                with self.subTest(row=row,phase=phase):
                    self.assertEqual(nova[target:target+15],expected)
                    self.assertGreater(nova[target+6],0)
        self.assertEqual(quiet,set(REGULAR_FIRE_ALLOWANCES))

    def test_regular_pressure_never_drops_for_any_dip_or_parameter_phase(self):
        nova=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        def word(address):
            return int.from_bytes(nova[address:address+2], 'little')
        for d in range(8):
            previous=None
            for rank in range(18):
                row=rank+int(d>=4)
                for phase in (0,1,2):
                    p=word(0x41df+row*4+min(phase,1)*2)
                    cooldown=nova[p]+6-2*d
                    fire=nova[p+1]+4*d-12
                    pause=nova[p+2]+12-4*d
                    with self.subTest(dip=d+1,rank=rank,phase=phase):
                        self.assertTrue(0<fire<=255 and 0<=pause<=255 and 0<=cooldown<=255)
                        # Compare each dimension independently. Smaller waits
                        # and larger velocity magnitudes increase pressure.
                        pressure=(fire,-pause,-cooldown,nova[p+3],nova[p+6],
                                  65536-word(0x4474+rank*2),65536-word(0x44c6+rank*2))
                        if previous:
                            self.assertTrue(all(b>=a for a,b in zip(previous,pressure)),(previous,pressure))
                        previous=pressure

if __name__=='__main__':unittest.main()
