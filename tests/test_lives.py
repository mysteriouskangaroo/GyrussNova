import copy,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from lives import FEATURE,validate

class LifeGuards(unittest.TestCase):
    @classmethod
    def setUpClass(cls):cls.image=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
    def test_current_source_build(self):self.assertEqual(len(validate(self.image,FEATURE)),2)
    def test_each_accounting_HUD_and_integrity_guard(self):
        # Command 6 selects the HUD at 062C. The CPIR at 1632..1633
        # matches the selected player's score against life thresholds.
        for a in (0x062c,0x091f,0x164c,0x42dc,0x42ee,0x430f,0x4c57,0x54fd,0x54ac,0x531d,0x42fe,0x42ff,0x06ee,0x1654,0x4bf4,0x1631,0x1633,0x163e):
            with self.subTest(address=hex(a)):
                b=bytearray(self.image);b[a]^=1
                with self.assertRaises(ValueError):validate(b,FEATURE)
    def test_unreviewed_layout_rejected(self):
        f=copy.deepcopy(FEATURE);f['maximum']=256
        with self.assertRaises(ValueError):validate(self.image,f)

if __name__=='__main__':unittest.main()
