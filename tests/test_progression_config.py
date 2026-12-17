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
            row.update(formation_speed_percent=(100,125,150)[i%3],
                       enemy_speed_percent=(150,100,125)[i%3],
                       enemy_fire_percent=(100,110,130)[i%3])
        values=p.encode(self.document)
        for board in range(1,257):
            self.assertEqual(p.profile_for_board(board,self.document),values[(board-1)//24])
        for board in (0,257):
            with self.assertRaises(ValueError):p.profile_for_board(board,self.document)

    def test_workbook_and_runtime_are_exactly_synchronized(self):
        from tuning_workbook import read_workbook
        self.assertEqual(read_workbook(),self.document)

    def test_geometry_profiles_follow_edited_configuration(self):
        from test_entry_bins import active_profiles
        self.assertEqual(active_profiles(self.document),((100,125),(125,150),(150,175),(100,150)))
        self.document['loops'][0].update(formation_speed_percent=150,bonus_speed_percent=100)
        self.assertEqual(active_profiles(self.document)[0],(150,100))

    def test_unsupported_values_and_capacity_are_rejected(self):
        for key,value in (('formation_speed_percent',200),('enemy_speed_percent','125'),('enemy_fire_percent',125),('loop',2),('bonus_speed_percent',25),('bonus_launch_spacing_percent',110)):
            d=copy.deepcopy(self.document);d['loops'][0][key]=value
            with self.assertRaises(ValueError):p.encode(d)
        for bad in ({},dict.fromkeys(p.ENTRY_PHASES,True),dict.fromkeys(p.ENTRY_PHASES,14),dict.fromkeys(p.ENTRY_PHASES,-1)):
            d=copy.deepcopy(self.document);d['loops'][0]['center_attack_entry_max']=bad
            with self.assertRaises(ValueError):p.encode(d)
        self.document['loops'].pop()
        with self.assertRaises(ValueError):p.encode(self.document)

    def test_exact_requested_table_and_independent_bonus_controls(self):
        self.assertEqual(p.encode(self.document),bytes.fromhex('4095e6fa80808080808080'))
        for speed,code in p.BONUS_SPEED_CODES.items():
            for spacing in (100,125):
                self.document['loops'][0].update(bonus_speed_percent=speed,bonus_launch_spacing_percent=spacing)
                self.assertEqual(p.encode(self.document)[0] & 0xc0,
                                 code<<6)
                self.assertEqual(bool(p.encode_density(self.document)[2]&64),spacing==125)

    def test_native_presets_encode_no_override(self):
        for row in self.document['loops']:
            row.update(formation_speed_percent=100,enemy_speed_percent=100,enemy_fire_percent=100,bonus_speed_percent=100,bonus_launch_spacing_percent=100)
        self.assertEqual(p.encode(self.document),bytes(11))

    def test_center_capacity_is_split_without_exceeding_either_limit(self):
        for total in range(14):
            for entry in range(14):
                self.document['loops'][0].update(center_attack_max=total,
                    center_attack_entry_max=dict.fromkeys(p.ENTRY_PHASES,entry))
                data=p.encode_density(self.document)
                for phase in range(4):
                    cap=min(total,entry)if phase<3 else total
                    code=data[110+cap];native=code&15;extra=code>>4;shots=data[0]>>4
                    self.assertEqual((native&15)+extra,min(total,entry)if phase<3 else total)
                    self.assertEqual(native&128,0)
                    self.assertLessEqual(native&15,10)
                    self.assertLessEqual(extra,3)
                    self.assertEqual(shots,10)

    def test_requested_wave_caps_on_every_loop(self):
        data=p.encode_density(self.document)
        for i in range(11):
            row=data[i*10:i*10+3]
            totals=[min(row[0]&15,cap)for cap in (row[1]&15,row[1]>>4,row[2]&15)]+[row[0]&15]
            self.assertEqual(totals,[0,0,2,13])

    def test_density_controls_reject_unsupported_counts_and_types(self):
        for key,value in (('center_attack_max',-1),('center_attack_max',14),('center_attack_max',True),
                          ('center_attack_entry_max',True),('enemy_bullet_max',-1),
                          ('enemy_bullet_max',11),('enemy_bullet_max',3.5),('enemy_bullet_max',False)):
            d=copy.deepcopy(self.document);d['loops'][0][key]=value
            with self.assertRaisesRegex(ValueError,'Density controls'):
                p.encode(d)

    def test_density_controls_do_not_change_speed_profiles(self):
        before=p.encode(self.document)
        for i,row in enumerate(self.document['loops']):
            row.update(center_attack_max=i,center_attack_entry_max=dict.fromkeys(p.ENTRY_PHASES,i),enemy_bullet_max=10-i)
        self.assertEqual(p.encode(self.document),before)
        self.assertEqual(len(p.encode_density(self.document)),132)

    def test_encounter_values_and_timer_quantization_are_guarded(self):
        from encounter_tuning import encode,interval
        row=self.document['loops'][0]
        self.assertEqual(encode(row),bytes((84,0,0,0,0,0,0)))
        row.update(beam_width_max_percent=200,enemy_shot_speed_max_percent=150,enemy_shot_spread_max_percent=200)
        self.assertEqual(encode(row)[:2],bytes((128,255)))
        self.assertEqual(encode(row)[-1],19)
        row.update(asteroid_interval_min_seconds=1,asteroid_interval_max_seconds=2,
                   beam_interval_min_seconds=2,beam_interval_max_seconds=4)
        self.assertEqual(interval(row,'asteroid'),(61,121))
        self.assertEqual(interval(row,'beam'),(61,121))
        for key,value in (('enemy_shot_speed_max_percent',99),('enemy_shot_speed_max_percent',151),
                          ('enemy_shot_spread_max_percent',201),('beam_width_max_percent',201),
                          ('beam_width_max_percent',True),('asteroid_interval_min_seconds',None),
                          ('asteroid_interval_max_seconds',10),('beam_interval_max_seconds',float('nan'))):
            d=copy.deepcopy(row);d[key]=value
            with self.assertRaises(ValueError):encode(d)

if __name__=='__main__':unittest.main()
