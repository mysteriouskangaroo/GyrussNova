"""Edits in the actual workbook must reach the compiler or fail without writes."""
import copy
import json
from pathlib import Path
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'tools'))
import progression as p
import tuning_workbook as w
from openpyxl import load_workbook


class WorkbookTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.path = Path(self.temp.name)/'tuning.xlsx'
        shutil.copy2(w.WORKBOOK, self.path)
        self.document = json.loads(p.CONFIG.read_text())

    def edit(self, **cells):
        book = load_workbook(self.path)
        for address, value in cells.items():
            book['Tuning'][address] = value
        book.save(self.path)
        book.close()

    def test_shipped_workbook_keeps_all_settings_and_explanations(self):
        self.assertEqual(w.read_workbook(self.path), self.document)
        book = load_workbook(self.path)
        self.addCleanup(book.close)
        self.assertEqual(book.sheetnames, ['Tuning', 'Field guide', 'How to use'])
        self.assertEqual(book['Tuning'].freeze_panes, 'C5')
        self.assertEqual(book['Tuning'].tables['LoopTuning'].ref, 'A4:U15')
        self.assertEqual(len(book['Tuning'].data_validations.dataValidation), 19)
        for i in range(1, 22):
            self.assertIsNotNone(book['Tuning'].cell(4, i).comment)
            self.assertTrue(book['Field guide'].cell(i+1, 2).value)

    def test_edited_cells_reach_actual_profile_and_encounter_bytes(self):
        self.edit(C5=125, D5=150, E5=130, F5=175, G5=125, H5=7,
                  I5=1, J5=2, K5=3, L5=8, M5=150, N5=200,
                  O5=1, P5=2, Q5=2, R5=4, S5=200, T5='Yes', U5=200)
        destination = Path(self.temp.name)/'config.json'
        edited = w.import_workbook(self.path, destination)
        expected = copy.deepcopy(self.document)
        expected['loops'][0].update(formation_speed_percent=125, enemy_speed_percent=150,
            enemy_fire_percent=130, bonus_speed_percent=175, bonus_launch_spacing_percent=125, formation_launch_spacing_percent=200,
            center_attack_max=7, center_attack_entry_max=dict(zip(p.ENTRY_PHASES,(1,2,3))),
            enemy_bullet_max=8, enemy_shot_speed_max_percent=150,
            enemy_shot_spread_max_percent=200, asteroid_interval_min_seconds=1,
            asteroid_interval_max_seconds=2, beam_interval_min_seconds=2,
            beam_interval_max_seconds=4, beam_width_max_percent=200,random_formations=True)
        self.assertEqual(edited, expected)
        self.assertEqual(json.loads(destination.read_text()), expected)
        self.assertEqual(p.encode(edited)[0], 0xf9)
        self.assertEqual(p.encode_density(edited)[:10], bytes((0x87,0x21,0xc3,128,255,61,121,61,121,19)))
        self.assertEqual(p.encode_density(edited)[124]&15,7)
        self.assertEqual(edited['loops'][1:],self.document['loops'][1:])

    def test_bad_edits_never_replace_generated_config(self):
        destination = Path(self.temp.name)/'config.json'
        destination.write_bytes(b'preserve this config')
        for cells in ({'C5':120},{'L5':11},{'O5':1},{'O5':2,'P5':1},
                      {'Q5':1,'R5':9},{'M5':'=100+25'},{'M5':1.25},
                      {'N5':True},{'B5':'1-25'},{'A6':1},{'C5':None},
                      {'A16':12},{'V4':'Extra field'},{'T5':'Maybe'},{'T5':True},{'U5':175},{'G5':175},{'U5':True}):
            with self.subTest(cells=cells):
                shutil.copy2(w.WORKBOOK,self.path)
                self.edit(**cells)
                with self.assertRaises(ValueError):
                    w.import_workbook(self.path,destination)
                self.assertEqual(destination.read_bytes(),b'preserve this config')
                self.assertFalse(destination.with_suffix('.json.pending').exists())

    def test_sorted_rows_still_map_to_loop_identities(self):
        book=load_workbook(self.path);sheet=book['Tuning']
        rows=list(sheet.iter_rows(min_row=5,max_row=15,values_only=True))
        for n,row in enumerate(reversed(rows),5):
            for i,value in enumerate(row,1):sheet.cell(n,i,value)
        book.save(self.path);book.close()
        self.assertEqual(w.read_workbook(self.path),self.document)

    def test_source_digest_detects_saved_workbook_changes(self):
        import project
        root=Path(self.temp.name)
        asm=root/'src/gyruss-nova/asm';asm.mkdir(parents=True)
        (asm/'sample.asm').write_text('ORG $0000\nDB $00\n')
        target=root/'GyrussNova-Tuning.xlsx';shutil.copy2(self.path,target)
        with patch.object(project,'ROOT',root):
            before=project.source_digest(asm)
            target.write_bytes(target.read_bytes()+b'changed')
            self.assertNotEqual(project.source_digest(asm),before)
            target.unlink()
            with self.assertRaisesRegex(ValueError,'workbook missing'):
                project.source_digest(asm)

    def test_new_export_roundtrips_spacing_and_guides(self):
        exported=Path(self.temp.name)/'export.xlsx'
        w.create_workbook(exported,self.document)
        self.assertEqual(w.read_workbook(exported),self.document)

    def test_export_will_not_overwrite_user_workbook(self):
        with self.assertRaisesRegex(ValueError,'Refusing to overwrite'):
            w.create_workbook(self.path,self.document)


if __name__=='__main__':unittest.main()
