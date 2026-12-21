"""Guard sampler and hardware assumptions without original ROM inputs."""
import importlib.util
import json,sys
from pathlib import Path
import unittest

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
spec=importlib.util.spec_from_file_location('fire_project',ROOT/'tools/project.py')
project=importlib.util.module_from_spec(spec);spec.loader.exec_module(project)


class FireValidationTests(unittest.TestCase):
    def fixture(self):
        main=bytearray(24576)
        main[0x2c37:0x2c55]=bytes.fromhex('0e6e1e1a6a380696030300004600000e6e1e1a6a38069603037001460000')
        main[0x2195:0x2199]=bytes.fromhex('dd213093')
        main[0x21a4:0x21a6]=bytes.fromhex('0608')
        for a in range(0x4474,0x4498,2):main[a:a+2]=bytes.fromhex('67fe')
        main[0x5faf:0x5fb4]=bytes.fromhex('3a9a003e5a')
        feature=json.loads((ROOT/'src/gyruss-nova/asm/manifest.json').read_text())['features']['enemy_firepower_v1']
        return main,feature

    def test_reject_sampler_outside_supported_velocity_range(self):
        main,feature=self.fixture()
        project.check_enemy_fire(main,feature)
        for velocity in (0xfdff,0xfe68,0xff00):
            main[0x4474:0x4476]=velocity.to_bytes(2,'little')
            with self.assertRaisesRegex(ValueError,'sampler'):project.check_enemy_fire(main,feature)

    def test_reject_capacity_growth_parameter_damage_or_io_read(self):
        for address,value in ((0x21a5,9),(0x2c37,0),(0x5fb1,0xc0),(0x5fb2,0)):
            main,feature=self.fixture();main[address]=value
            with self.subTest(address=address),self.assertRaises(ValueError):project.check_enemy_fire(main,feature)
        main,feature=self.fixture();feature['pool_slots']=9
        with self.assertRaises(ValueError):project.check_enemy_fire(main,feature)
        main,feature=self.fixture()
        main[0x41df:0x41e1]=(0x4200).to_bytes(2,'little')
        main[0x4206]=9
        with self.assertRaisesRegex(ValueError,'allocator'):project.check_enemy_fire(main,feature)

    def test_native_parameter_cones_and_slot_limits_fit_arithmetic(self):
        # 19 progression/difficulty rows, two distinct-phase pointers per row,15-byte records.
        main=(ROOT/'src/gyruss-nova/build/cpu-main.bin').read_bytes()
        pointers={int.from_bytes(main[a:a+2],'little')for a in range(0x41df,0x41df+19*4,2)}
        for p in pointers:
            with self.subTest(record=hex(p)):
                self.assertTrue(0<=p<=len(main)-15)
                width=main[p+3]
                widened=width+width//4
                self.assertLessEqual(2*widened+1,255)
                self.assertLessEqual(main[p+6],8)

    def test_speed_limit_and_refresh_retry_bound(self):
        # Exhaust the guarded low-byte domain and every refresh-register phase.
        for low in range(104):
            threshold=169-low//3
            maximum=(threshold-1)&~1
            magnitude=512-low
            self.assertLessEqual(100*maximum,33*magnitude)
            self.assertGreaterEqual(100*maximum,32*magnitude)
        # Enemy-angle XOR changes retry ordering. Minimum threshold is the
        # worst case; larger stage thresholds can only accept more samples.
        for angle in range(128):
            for phase in range(128):
                samples=1
                while 2*(phase^angle)>=135:
                    phase=(phase+6)%128;samples+=1
                    self.assertLessEqual(samples,12)


if __name__=='__main__':unittest.main()
