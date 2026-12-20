"""Reject displacement scaling, repeated fire and broken dispatch/forecast hooks."""
import copy,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from progression import CLOCK_FEATURE,validate_motion_clock

class MotionClockGuards(unittest.TestCase):
    @classmethod
    def setUpClass(cls):cls.image=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
    def test_current_build(self):self.assertEqual(len(validate_motion_clock(self.image,CLOCK_FEATURE)),1)
    def test_all_sensitive_hooks(self):
        for a in (0x2339,0x2526,0x253d,0x2bb3,0x4f70,0x4f80,0x3346,0x4f11,0x3171,0x3179,0x51f2,0x0bec,0x0bf2,0x0bf9):
            with self.subTest(address=hex(a)):
                b=bytearray(self.image);b[a]^=1
                with self.assertRaises(ValueError):validate_motion_clock(b,CLOCK_FEATURE)
    def test_scaled_vectors_or_extra_RAM_rejected(self):
        for k,v in (('vector_scale_percent',150),('clock_ram',[0x9e40,0x9e50]),('fire_frame','virtual')):
            b=copy.deepcopy(CLOCK_FEATURE);b[k]=v
            with self.assertRaises(ValueError):validate_motion_clock(self.image,b)

if __name__=='__main__':unittest.main()
