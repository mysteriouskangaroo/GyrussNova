"""Edits in the actual workbook must reach the compiler or fail without writes."""
import copy
import json
from pathlib import Path
import shutil
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(1, str(Path(__file__).resolve().parents[1]/'tools'))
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

    def use_eleven_rows(self):
        # Tests that edit the legacy tail need a complete eleven-row fixture
        # even when the player's saved sheet only contains the playable trips.
        self.path = Path(self.temp.name)/'eleven.xlsx'
        w.create_workbook(self.path, self.document)

    def test_three_trips_fill_only_the_unplayable_tail(self):
        book = load_workbook(self.path)
        sheet = book['Tuning']
        sheet.delete_rows(8, 8)
        sheet.tables['LoopTuning'].ref = 'A4:Z7'
        sheet['P7'] = 117
        book.save(self.path)
        book.close()
        saved = self.path.read_bytes()
        actual = w.import_workbook(self.path, Path(self.temp.name)/'compact.json')
        self.assertEqual(self.path.read_bytes(), saved)
        self.assertEqual(actual['loops'][:2], self.document['loops'][:2])
        for i in range(3, 12):
            self.assertEqual(actual['loops'][i-1], dict(self.document['loops'][2],
                loop=i, enemy_shot_speed_max_percent=117))
        actual['loops'][4]['center_attack_entry_max']['3_warps'] = 99
        self.assertNotEqual(actual['loops'][2]['center_attack_entry_max']['3_warps'], 99)
        self.edit(A8=4)
        with self.assertRaises(ValueError):
            w.read_workbook(self.path)
        self.edit(A8=None, A7=4, B7='73-96')
        with self.assertRaisesRegex(ValueError, 'trips 1 through 3'):
            w.read_workbook(self.path)

    def test_compiled_limits_guard_all_loops_and_fields_before_import(self):
        self.use_eleven_rows()
        settings=Path(self.temp.name)/'slots.json'
        target=Path(self.temp.name)/'progression.json'
        target.write_text('{"unchanged":true}')
        self.edit(J15=12,K15=12,L15=12,M15=12,T15=10)
        settings.write_text('{"ordinary_movers":11,"enemy_bullets":9}')
        with patch.object(p,'SLOTS',settings):
            with self.assertRaises(ValueError) as error:
                w.import_workbook(self.path,target)
            for field in ('J','K','L','M','T'):
                self.assertIn(f'Tuning!{field}15',str(error.exception))
            self.assertEqual(target.read_text(),'{"unchanged":true}')
            self.edit(**{f'{field}{n}':9 for field in 'JKLMT' for n in range(5,16)})
            w.import_workbook(self.path,target)
            self.assertEqual(json.loads(target.read_text())['loops'][10]['enemy_bullet_max'],9)

    def test_compiled_slot_prefixes_and_invalid_settings(self):
        doc=copy.deepcopy(self.document)
        for row in doc['loops']:
            row.update(center_attack_max=10,enemy_bullet_max=1,center_attack_entry_max=dict.fromkeys(p.ENTRY_PHASES,0))
        for movers in range(10,13):
            for shots in range(1,11):
                table=p.encode_density(doc,(movers,shots))
                for n,code in enumerate(table[110:124]):
                    self.assertLessEqual(code>>4,movers-10)
                    self.assertLessEqual(code&15,10)
                    self.assertEqual((code>>4)+(code&15),min(n,movers))
        settings=Path(self.temp.name)/'slots.json'
        for movers,shots in ((9,10),(13,10),(11,11),(11,0),(12,True),(12.0,10)):
            settings.write_text(json.dumps(dict(ordinary_movers=movers,enemy_bullets=shots)))
            with self.assertRaises(ValueError):
                p.slot_limits(settings)

    def use_ungrouped_layout(self, legacy_labels=False):
        document = w.read_workbook(self.path)
        book = load_workbook(self.path)
        sheet = book['Tuning']
        for i, (key, heading, *_rest) in enumerate(w.UNGROUPED_COLUMNS, 1):
            heading = w.LEGACY_BY_KEY[key] if legacy_labels else heading
            sheet.cell(4, i, heading)
            sheet.tables['LoopTuning'].tableColumns[i-1].name = heading
            for n, row in enumerate(document['loops'], 5):
                sheet.cell(n, i, w.field_value(row, key))
        w.set_validations(sheet, w.UNGROUPED_COLUMNS)
        book.save(self.path)
        book.close()

    def test_shipped_workbook_keeps_all_settings_and_explanations(self):
        self.assertEqual(w.read_workbook(self.path), self.document)
        book = load_workbook(self.path)
        self.addCleanup(book.close)
        self.assertEqual(book.sheetnames, ['Tuning', 'Field guide', 'How to use'])
        last = max(cell.row for cell in book['Tuning']['A'] if cell.value is not None)
        self.assertIn(last, (7, 15))
        self.assertEqual(book['Tuning'].tables['LoopTuning'].ref, f'A4:Z{last}')
        self.assertEqual(len(book['Tuning'].data_validations.dataValidation), 24)
        for i in range(1, 27):
            self.assertIsNotNone(book['Tuning'].cell(4, i).comment)
            self.assertTrue(book['Field guide'].cell(i+1, 2).value)

    def test_edited_cells_reach_actual_profile_and_encounter_bytes(self):
        self.edit(C5=125, D5=200, E5=175, F5=125, G5='Yes', H5='Yes', I5=150,
                  J5=7, K5=1, L5=2, M5=3, N5=130, O5=120, T5=8,
                  P5=150, Q5=117, R5=200, S5=125, U5=1, V5=2, W5=2, X5=4, Y5=200)
        destination = Path(self.temp.name)/'config.json'
        edited = w.import_workbook(self.path, destination)
        expected = copy.deepcopy(self.document)
        expected['loops'][0].update(formation_speed_percent=125, enemy_speed_percent=150,
            enemy_fire_percent=130, formation_fire_percent=120, formation_shot_speed_max_percent=117, bonus_speed_percent=175, bonus_launch_spacing_percent=125, formation_launch_spacing_percent=200,
            center_attack_max=7, center_attack_entry_max=dict(zip(p.ENTRY_PHASES,(1,2,3))),
            enemy_bullet_max=8, enemy_shot_speed_max_percent=150,
            enemy_shot_spread_max_percent=200, formation_shot_spread_max_percent=125, asteroid_interval_min_seconds=1,
            asteroid_interval_max_seconds=2, beam_interval_min_seconds=2,
            beam_interval_max_seconds=4, beam_width_max_percent=200,random_formations=True,include_enemy_formations=True)
        self.assertEqual(edited, expected)
        self.assertEqual(json.loads(destination.read_text()), expected)
        self.assertEqual(p.encode(edited)[0], 0xf9)
        self.assertEqual(p.encode_density(edited)[:10], bytes((0x87,0x21,0xe3,128,255,61,121,61,121,19)))
        self.assertEqual(p.encode_density(edited)[124]&15,7)
        self.assertEqual(edited['loops'][1:],self.document['loops'][1:])

    def test_bad_edits_never_replace_generated_config(self):
        destination = Path(self.temp.name)/'config.json'
        destination.write_bytes(b'preserve this config')
        for cells in ({'C5':120},{'T5':11},{'O5':125},{'Q5':151},{'Q5':99},{'U5':1},{'U5':2,'V5':1},
                      {'W5':1,'X5':9},{'P5':'=100+25'},{'P5':1.25},
                      {'Q5':True},{'B5':'1-25'},{'A6':1},{'C5':None},
                      {'A16':12},{'W4':'Extra field'},{'R5':99},{'R5':201},{'R5':115.5},{'R5':None},{'H5':'Maybe'},{'H5':True},{'G5':'Maybe'},{'G5':True},{'D5':175},{'F5':175},{'D5':True}):
            with self.subTest(cells=cells):
                shutil.copy2(w.WORKBOOK,self.path)
                self.edit(**cells)
                with self.assertRaises(ValueError):
                    w.import_workbook(self.path,destination)
                self.assertEqual(destination.read_bytes(),b'preserve this config')
                self.assertFalse(destination.with_suffix('.json.pending').exists())

    def test_grouping_moves_appended_formation_aim_next_to_regular_aim(self):
        book = load_workbook(self.path)
        sheet = book['Tuning']
        sheet.delete_cols(24, 3)
        del sheet.tables['LoopTuning'].tableColumns[23:]
        for i, (key, heading, *_rest) in enumerate(w.PREVIOUS_GROUPED_COLUMNS, 1):
            sheet.cell(4, i, heading)
            sheet.tables['LoopTuning'].tableColumns[i-1].name = heading
            for n, row in enumerate(self.document['loops'], 5):
                sheet.cell(n, i, w.field_value(row, key))
        sheet['P6'], sheet['V6'], sheet['W6'] = 193, 85, 125
        book.save(self.path)
        book.close()
        before = w.read_workbook(self.path)
        w.group_workbook(self.path, self.path)
        self.assertEqual(w.read_workbook(self.path), before)
        book = load_workbook(self.path)
        self.addCleanup(book.close)
        sheet = book['Tuning']
        self.assertEqual([sheet[c].value for c in ('R6', 'S6', 'Z6')], [193, 125, 85])
        self.assertEqual(sheet['N3'].value, 'ENEMY FIRING')
        self.assertIn('N3:T3', sheet.merged_cells)

    def test_older_workbook_preserves_each_loops_shared_aim(self):
        book = load_workbook(self.path)
        sheet = book['Tuning']
        sheet.delete_cols(23, 4)
        del sheet.tables['LoopTuning'].tableColumns[22:]
        for i, (key, heading, *_rest) in enumerate(w.PREVIOUS_GROUPED_COLUMNS[:22], 1):
            sheet.cell(4, i, heading)
            for n, row in enumerate(self.document['loops'], 5):
                sheet.cell(n, i, w.field_value(row, key))
        sheet['P4'] = 'Enemy aim variation: max %'
        sheet['P5'], sheet['P6'] = 100, 137
        book.save(self.path)
        book.close()
        old = w.read_workbook(self.path)
        self.assertEqual([row['formation_shot_spread_max_percent'] for row in old['loops']],
                         [row['enemy_shot_spread_max_percent'] for row in old['loops']])
        w.group_workbook(self.path, self.path)
        self.assertEqual(w.read_workbook(self.path),old)
        self.edit(S6=200)
        edited = w.read_workbook(self.path)['loops'][1]
        self.assertEqual(edited['enemy_shot_spread_max_percent'],137)
        self.assertEqual(edited['formation_shot_spread_max_percent'],200)

    def test_shared_frequency_and_speed_migrate_by_loop_and_then_edit_independently(self):
        book = load_workbook(self.path)
        sheet = book['Tuning']
        sheet.delete_cols(24, 3)
        del sheet.tables['LoopTuning'].tableColumns[23:]
        for i, (key, heading, *_rest) in enumerate(w.SHARED_FIRE_COLUMNS, 1):
            sheet.cell(4, i, heading)
            for n, row in enumerate(self.document['loops'][:3], 5):
                sheet.cell(n, i, w.field_value(row, key))
        sheet['M4'], sheet['O4'] = 'Enemy firing frequency %', 'Enemy bullet speed: max %'
        sheet['M6'], sheet['O6'] = 120, 137
        book.save(self.path)
        book.close()
        w.group_workbook(self.path, self.path)
        row = w.read_workbook(self.path)['loops'][1]
        self.assertEqual((row['formation_fire_percent'], row['formation_shot_speed_max_percent']), (120, 137))
        self.edit(O6=100, Q6=110)
        row = w.read_workbook(self.path)['loops'][1]
        self.assertEqual((row['enemy_fire_percent'], row['enemy_shot_speed_max_percent']), (120, 137))
        self.assertEqual((row['formation_fire_percent'], row['formation_shot_speed_max_percent']), (100, 110))

    def test_beam_gap_cap_and_validation(self):
        for path in (self.path, Path(self.temp.name)/'export.xlsx'):
            if path != self.path:
                w.create_workbook(path, self.document)
            book = load_workbook(path)
            self.addCleanup(book.close)
            sheet = book['Tuning']
            rules = sheet.data_validations.dataValidation
            for column, limit in (('Y', '250'), ('P', '150'), ('Q', '150'), ('R', '200'), ('S', '200')):
                for n in range(5, 8):
                    rule, = [r for r in rules if f'{column}{n}' in r.sqref]
                    self.assertEqual((rule.type, rule.formula1, rule.formula2), ('whole', '100', limit))
            self.assertIn('100..250', sheet['Y4'].comment.text)
            self.assertEqual(book['Field guide']['D26'].value, 'Integer 100..250')
        self.use_eleven_rows()
        self.edit(Y5=100, Y6=200, Y7=225, Y8=250)
        document = w.read_workbook(self.path)
        self.assertEqual(list(p.encode_density(document)[9:40:10]), [0,19,26,35])
        for bad in (99, 250.5, 251):
            self.edit(Y8=bad)
            with self.assertRaises(ValueError):
                w.read_workbook(self.path)

    def test_center_armor_chance(self):
        self.use_eleven_rows()
        self.edit(Z5=0, Z6=50, Z7=75, Z8=100, Z9=25)
        doc = w.read_workbook(self.path)
        self.assertEqual(p.armor_thresholds(doc)[:5], bytes((0,128,192,255,64)))
        for invalid in (-1, 101, 0.5, 'yes', '=50'):
            self.edit(Z5=invalid)
            with self.assertRaises(ValueError):
                w.read_workbook(self.path)

    def test_sorted_rows_still_map_to_loop_identities(self):
        book=load_workbook(self.path);sheet=book['Tuning']
        rows=list(sheet.iter_rows(min_row=5,values_only=True))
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
        # Pane position is a view preference on edited workbooks.
        book=load_workbook(exported)
        self.addCleanup(book.close)
        self.assertEqual(book['Tuning'].freeze_panes, 'C5')

    def test_slowdown_titles_preserve_import_of_previous_grouped_headers(self):
        exported = Path(self.temp.name)/'new-titles.xlsx'
        w.create_workbook(exported, self.document)
        book = load_workbook(exported)
        sheet = book['Tuning']
        marked = []
        for i, (key, heading, *_rest) in enumerate(w.COLUMNS, 1):
            if key in w.SLOWDOWN_RISKS:
                self.assertTrue(sheet.cell(4, i).value.endswith(w.SLOWDOWN_MARKER))
                self.assertIn(w.SLOWDOWN_RISKS[key][1], sheet.cell(4, i).comment.text)
                marked.append(sheet.cell(4, i).column_letter)
            else:
                self.assertNotIn(w.SLOWDOWN_MARKER, heading)
            sheet.cell(4, i, w.PLAYER_HELP[key][0])
        self.assertEqual(marked, ['C', 'E', 'I'])
        self.assertTrue(all(len(dv.promptTitle) <= 32 for dv in sheet.data_validations.dataValidation))
        book.save(exported)
        book.close()
        self.assertEqual(w.read_workbook(exported), self.document)
        restored = Path(self.temp.name)/'marked.xlsx'
        w.clarify_workbook(exported, restored)
        self.assertEqual(w.read_workbook(restored), self.document)
        book = load_workbook(restored)
        self.addCleanup(book.close)
        self.assertEqual([c.value for c in book['Tuning'][4]], [c[1] for c in w.COLUMNS])

    def test_legacy_labels_still_import_but_misplaced_columns_fail(self):
        self.use_ungrouped_layout(legacy_labels=True)
        self.assertEqual(w.read_workbook(self.path), self.document)
        self.edit(C4=w.UNGROUPED_COLUMNS[3][1], D4=w.UNGROUPED_COLUMNS[2][1])
        with self.assertRaisesRegex(ValueError, 'headers changed'):
            w.read_workbook(self.path)

    def test_clarifying_saved_workbook_preserves_edited_settings_and_table(self):
        self.edit(C5=125, E5=150, J5=4, U5=2, V5=3, D5=200)
        expected = w.read_workbook(self.path)
        before_book = load_workbook(self.path)
        before = list(before_book['Tuning'].iter_rows(min_row=5, max_row=15, values_only=True))
        before_book.close()
        output = Path(self.temp.name)/'clearer.xlsx'
        w.clarify_workbook(self.path, output)
        self.assertEqual(w.read_workbook(output), expected)
        self.assertEqual(p.encode(w.read_workbook(output)), p.encode(expected))
        self.assertEqual(p.encode_density(w.read_workbook(output)), p.encode_density(expected))
        book = load_workbook(output)
        self.addCleanup(book.close)
        sheet = book['Tuning']
        self.assertEqual(list(sheet.iter_rows(min_row=5, max_row=15, values_only=True)), before)
        self.assertEqual([c.value for c in sheet[4]], [c[1] for c in w.COLUMNS])
        self.assertEqual([c.name for c in sheet.tables['LoopTuning'].tableColumns], [c[1] for c in w.COLUMNS])
        self.assertEqual(len(sheet.data_validations.dataValidation), 24)
        for i in range(1, 27):
            self.assertIn('Example:', sheet.cell(4, i).comment.text)
            self.assertTrue(book['Field guide'].cell(i+1, 5).value)
        self.assertIn('Between whole formations', [row[0].value for row in book['How to use']])

    def test_grouping_preserves_saved_meanings_notes_filters_and_timer_rules(self):
        from openpyxl.comments import Comment
        from openpyxl.worksheet.filters import SortCondition, SortState
        self.use_ungrouped_layout()
        self.edit(C5=125, D5=150, E5=130, F5=175, G5=125, H5=7,
                  I5=1, J5=2, K5=3, L5=8, M5=150, N5=200,
                  O5=1, P5=2, Q5=2, R5=4, S5=200, T5='Yes', U5=200)
        expected = w.read_workbook(self.path)
        book = load_workbook(self.path)
        sheet = book['Tuning']
        sheet['U5'].comment = Comment('My combat spacing choice', 'Player')
        sheet.tables['LoopTuning'].autoFilter.add_filter_column(3, ['150'])
        sheet.tables['LoopTuning'].sortState = SortState(ref='A4:Z15',
            sortCondition=[SortCondition(ref='D5:D15')])
        book.save(self.path)
        book.close()
        output = Path(self.temp.name)/'grouped.xlsx'
        w.group_workbook(self.path, output)
        actual = w.read_workbook(output)
        self.assertEqual(actual, expected)
        self.assertEqual(p.encode(actual), p.encode(expected))
        self.assertEqual(p.encode_density(actual), p.encode_density(expected))
        book = load_workbook(output)
        self.addCleanup(book.close)
        sheet = book['Tuning']
        self.assertEqual(sheet['D5'].comment.text, 'My combat spacing choice')
        self.assertEqual(sheet.tables['LoopTuning'].autoFilter.filterColumn[0].colId, 8)
        self.assertEqual(sheet.tables['LoopTuning'].sortState.sortCondition[0].ref, 'I5:I15')
        self.assertEqual([sheet.cell(3, i).value for i in (1, 3, 9, 14, 21, 23, 26)], [g[0] for g in w.GROUPS])
        rules = {str(dv.sqref): dv for dv in sheet.data_validations.dataValidation}
        self.assertEqual(rules['D5:D15'].formula1, '"100,125,150,200"')
        self.assertEqual(rules['G5:G15'].formula1, '"Yes,No"')
        self.assertEqual(rules['H5:H15'].formula1, '"Yes,No"')
        self.assertIn('N3:T3', sheet.merged_cells)
        self.assertEqual(rules['R5:R15'].formula1, '100')
        self.assertEqual(rules['R5:R15'].formula2, '200')
        self.assertIn('LOWER(U5)', rules['U5:U15'].formula1)
        self.assertIn('LOWER(W5)', rules['W5:W15'].formula1)
        self.assertIn('8.415', rules['W5:W15'].formula1)
        repeated = Path(self.temp.name)/'regrouped.xlsx'
        w.group_workbook(output, repeated)
        self.assertEqual(w.read_workbook(repeated), expected)

    def test_grouping_legacy_labels_preserves_settings(self):
        self.use_ungrouped_layout(legacy_labels=True)
        output = Path(self.temp.name)/'grouped.xlsx'
        w.group_workbook(self.path, output)
        self.assertEqual(w.read_workbook(output), self.document)

    def test_export_will_not_overwrite_user_workbook(self):
        with self.assertRaisesRegex(ValueError,'Refusing to overwrite'):
            w.create_workbook(self.path,self.document)


if __name__=='__main__':unittest.main()