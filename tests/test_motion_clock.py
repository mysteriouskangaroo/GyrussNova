"""Reject displacement scaling, repeated fire and broken dispatch/forecast hooks."""
import copy,json,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
from progression import CLOCK_FEATURE,CONFIG,compiled_actor_target,fast_independent,fast_chance,movement_policy,validate_motion_clock,movement_rates,fire_min_rates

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
                self.assertEqual(fast_chance(doc),key=='bonus_speed_percent')
                self.assertEqual(fast_independent(doc),key=='enemy_speed_percent')
                self.assertEqual(movement_policy(doc),'formation')
                self.assertEqual(compiled_actor_target(doc),0x4905)
                row[key]=100
        doc['loops'][1]['formation_speed_percent']=125
        doc['loops'][2]['formation_speed_percent']=150
        self.assertEqual(movement_policy(doc),'formation')
        for key in keys[1:]:
            doc['loops'][-1][key]=150
            self.assertEqual(movement_policy(doc),'formation')
            doc['loops'][-1][key]=100
        doc['loops'][1]['enemy_speed_percent']=150
        doc['loops'][2]['bonus_speed_percent']=175
        self.assertTrue(fast_independent(doc))
        self.assertTrue(fast_chance(doc))
        self.assertEqual(movement_policy(doc),'formation')

    def test_chance_guards(self):
        if fast_chance():
            for addr in (0x2978,0x316d,0x27fb):
                with self.subTest(address=hex(addr)):
                    b=bytearray(self.image);b[addr]^=1
                    with self.assertRaises(ValueError):validate_motion_clock(b,CLOCK_FEATURE)

    def test_attack_guards(self):
        if fast_independent():
            for addr in (0x2628,0x2661,0x4641,0x4713,0x478f,0x4ed3,0x4eed):
                b=bytearray(self.image);b[addr]^=1
                with self.assertRaises(ValueError):validate_motion_clock(b,CLOCK_FEATURE)

    def test_extra_fire_schedule(self):
        rates=fire_min_rates()
        for code,mask in enumerate((0x11,0x13,0x33,0x37)):
            for frame in range(256):
                block=(frame>>4)&7
                self.assertEqual((frame&0x30)==0 or (code<<4)>=rates[block],
                                 bool(mask & (1<<block)))

    def test_entry_and_bonus_rates(self):
        rates=movement_rates()
        self.assertEqual(list(rates),[16,20,24,28,20,25,30,35,24,30,36,42])
        self.assertEqual(self.image[0xbbc:0xbc8],rates)
        for rate in rates:
            for carry in range(16):
                total=0
                for frame in range(1,257):
                    steps,carry_out=divmod((carry+(frame-1)*rate)%16+rate,16)
                    self.assertIn(steps,(1,2,3))
                    total+=steps
                    self.assertEqual(16*total+carry_out,carry+frame*rate)

    def test_all_sensitive_hooks(self):
        for a in (0x0370,0x335e,0x0bbc,0x0bc7,0x0bc8,0x0bd7,0x0be5,0x275b,0x27e0,0x26dc,0x2622,0x267d,0x26e9,0x3ca9,0x3d09,0x3166,0x316b,0x2339,0x2360,0x1efb,0x2526,0x253d,0x2543,0x08f0,0x08f5,0x21a6,0x2d01,0x3155,0x2bb3,0x2bbd,0x2bc2,0x4f70,0x4f80,0x3346,0x4f11,0x3171,0x3179,0x51f2,0x0bec,0x0bf2,0x0bf9):
            with self.subTest(address=hex(a)):
                b=bytearray(self.image);b[a]^=1
                with self.assertRaises(ValueError):validate_motion_clock(b,CLOCK_FEATURE)
    def test_scaled_vectors_or_extra_RAM_rejected(self):
        for k,v in (('vector_scale_percent',150),('clock_ram',[0x9e40,0x9e50]),('fire_frame','virtual')):
            b=copy.deepcopy(CLOCK_FEATURE);b[k]=v
            with self.assertRaises(ValueError):validate_motion_clock(self.image,b)

if __name__=='__main__':unittest.main()
