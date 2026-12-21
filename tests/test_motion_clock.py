"""Reject displacement scaling, repeated fire and broken dispatch/forecast hooks."""
import copy,json,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from progression import CLOCK_FEATURE,CONFIG,compiled_actor_target,validate_motion_clock

class MotionClockGuards(unittest.TestCase):
    @classmethod
    def setUpClass(cls):cls.image=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
    def test_current_build(self):self.assertEqual(len(validate_motion_clock(self.image,CLOCK_FEATURE)),1)
    def test_whole_workbook_dispatch(self):
        doc=json.loads(CONFIG.read_text())
        keys=('formation_speed_percent','enemy_speed_percent','bonus_speed_percent')
        for row in doc['loops']:
            for key in keys:row[key]=100
        for row in doc['loops']:
            row['enemy_fire_percent']=110
            self.assertEqual(compiled_actor_target(doc),0x4905)
            for key in keys:
                row[key]=125
                self.assertEqual(compiled_actor_target(doc),0x2518)
                row[key]=100
    def test_all_sensitive_hooks(self):
        for a in (0x2339,0x2360,0x1efb,0x2526,0x253d,0x2543,0x08f0,0x08f5,0x21a6,0x2d01,0x3155,0x2bb3,0x2bbd,0x2bc2,0x4f70,0x4f80,0x3346,0x4f11,0x3171,0x3179,0x51f2,0x0bec,0x0bf2,0x0bf9):
            with self.subTest(address=hex(a)):
                b=bytearray(self.image);b[a]^=1
                with self.assertRaises(ValueError):validate_motion_clock(b,CLOCK_FEATURE)
    def test_scaled_vectors_or_extra_RAM_rejected(self):
        for k,v in (('vector_scale_percent',150),('clock_ram',[0x9e40,0x9e50]),('fire_frame','virtual')):
            b=copy.deepcopy(CLOCK_FEATURE);b[k]=v
            with self.assertRaises(ValueError):validate_motion_clock(self.image,b)

if __name__=='__main__':unittest.main()
