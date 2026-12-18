"""One editable workbook for all loop settings; validate before generating JSON."""
from __future__ import annotations
import argparse
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WORKBOOK = ROOT / 'GyrussNova-Tuning.xlsx'
CONFIG = ROOT / 'src/gyruss-nova/asm/progression.json'
HEADER_ROW, FIRST_ROW, LAST_ROW = 4, 5, 15

# key, heading, explanation, baseline, supported values. Nested keys use dots.
COLUMNS = (
    ('loop', 'Loop', 'One trip through Neptune, Uranus, Saturn, Jupiter, Mars and Earth: 24 boards including chance stages. Keep the eleven loop identities.', 'Not a percentage', '1..11, each exactly once'),
    ('boards', 'Boards', 'Overall board numbers covered by this loop. The eight-bit counter wraps after board 256. This column is derived; do not edit it.', 'Not a percentage', 'Derived from Loop'),
    ('formation_speed_percent', 'Entry %', 'Rate of native formation steps, route timers and within-group launch delays together. Higher values traverse the same paths and relative layouts faster. Applies to combat and chance entries.', '100 = native formation movement', '100,125,150'),
    ('enemy_speed_percent', 'Enemy %', 'Rate of complete native movement and turn updates for independent attackers. Native step sizes stay fixed; movement, turn logic and movement timers advance together. Firing opportunities stay on real game frames.', '100 = native movement at the current difficulty', '100,125,150'),
    ('enemy_fire_percent', 'Fire %', 'Opportunities to attempt enemy fire. Native cooldowns, aiming gates, population and bullet caps still apply. Actual bullet counts need not increase by exactly this percentage. Chance enemies never shoot.', '100 = current Nova opportunities (already 25% above stock)', '100,110,120,130'),
    ('bonus_speed_percent', 'Bonus %', 'Chance-stage clock multiplier. Multiplies Entry %: Entry 150 and Bonus 175 give 262.5% native movement ticks, without enlarging the path. Within-group launch delays use the same clock. Music, score awards and planet travel keep their timing.', '100 = stock chance clock', '100,125,150,175'),
    ('bonus_launch_spacing_percent', 'Bonus spacing %', 'Wait between successive chance-stage enemies, independently of regular formations. Higher values create wider gaps along the same path and can lengthen the stage. Does not increase travel speed. Delays saturate at 255 ticks.', '100 = native chance launch waits', '100,125,150,200'),
    ('center_attack_max', 'Center max', 'Overall ceiling for ordinary center attackers after entry finishes. At most twelve ordinary movers use ten native and two private records; the thirteenth record is dedicated to the asteroid. A legacy ceiling of thirteen is effectively twelve. This does not add enemies. Zero blocks new releases.', 'Count, not a percentage', 'Integer 0..13'),
    ('center_attack_entry_max.3_warps', 'Entry max: 3 warps', 'Maximum concurrent ordinary center attackers while formations enter on a 3-warps board. Replacements are allowed. Effective ceiling is the smaller of this setting and Center max. Existing attackers finish normally.', '0 = no new center attackers during entry', 'Integer 0..13'),
    ('center_attack_entry_max.2_warps', 'Entry max: 2 warps', 'Same concurrent center-attacker ceiling during entry, for 2-warps boards. Counts ordinary attackers, not incoming formation members, orbs, asteroids or bullets.', '0 = no new center attackers during entry', 'Integer 0..13'),
    ('center_attack_entry_max.1_warp', 'Entry max: 1 warp', 'Same concurrent center-attacker ceiling during entry, for 1-warp/survival boards. Two means at most two at once, with replacements after retirement; not only two releases for the whole board.', '0 = no new center attackers during entry', 'Integer 0..13'),
    ('enemy_bullet_max', 'Bullets max', 'Ceiling on live enemy bullets. Zero disables new enemy shots. Native stage/population gates may allow fewer. Does not alter player shots. Chance enemies never shoot.', 'Count, not a percentage', 'Integer 0..10'),
    ('enemy_shot_speed_max_percent', 'Shot speed max %', 'Each enemy bullet randomly travels from native speed up to this cap toward the player. Changes actual radial velocity, not firing frequency. Fixed-point rounding can leave the fastest sample slightly below the cap.', '100 = stock stage bullet speed, no speed randomization', 'Integer 100..150'),
    ('enemy_shot_spread_max_percent', 'Shot spread max %', 'Above 100, add a random signed aim offset up to (value minus 100)% of the native firing half-cone. 150 adds up to half that cone to either side. This is not a percentage of the old Nova 30-degree lanes.', '100 = stock aiming, including native current/lead selection', 'Integer 100..200'),
    ('asteroid_interval_min_seconds', 'Asteroid min s', 'Minimum randomly selected start-to-start wait for the asteroid. Use stock in BOTH asteroid cells to retain native timing. New stages choose an initial wait. Active hazards, busy pools and native gates can delay appearances. Combat clock pauses during READY/travel.', 'stock = native timing', 'stock, or seconds > 0 and <= 4.2075'),
    ('asteroid_interval_max_seconds', 'Asteroid max s', 'Maximum asteroid start-to-start wait. Must be at least the minimum, or both cells must say stock. Rounded to native one-frame ticks. Cleanup resets the schedule; same-stage death retains native timer behavior.', 'stock = native timing', 'stock, or seconds > 0 and <= 4.2075'),
    ('beam_interval_min_seconds', 'Beam min s', 'Minimum randomly selected start-to-start wait for the beam enemy. Use stock in BOTH beam cells for native timing. A busy pool, active beam or native gate may delay the next appearance; the timer never forces allocation.', 'stock = native timing', 'stock, or seconds > 0 and <= 8.415'),
    ('beam_interval_max_seconds', 'Beam max s', 'Maximum beam start-to-start wait. Must be at least the minimum, or both cells must say stock. Rounded to native two-frame ticks. Uses the combat clock; chance stages retain their original rules.', 'stock = native timing', 'stock, or seconds > 0 and <= 8.415'),
    ('beam_width_max_percent', 'Beam width max %', 'Randomly choose endpoint distance from stock up to this cap at the same radius. This measures chord distance, not angle. Whole angular units round the cap down. Both endpoints, sweep and collisions use the chosen width; no extra sprites.', '100 = stock endpoint distance', 'Integer 100..200'),
    ('random_formations', 'Random formations', 'Choose formation types randomly instead of using the planet sequence. Entrance position and direction remain separate controls. Regular and chance-stage pools stay separate; native enemy identities and hardware pools are preserved.', 'No = original planet sequence; Yes = randomized formation types', 'Yes,No'),
    ('formation_launch_spacing_percent', 'Formation spacing %', 'Wait between successive regular formation enemies, including secondary streams. Wider spacing changes gaps along the path, not path size or movement speed. May lengthen a group. Delays saturate at 255 ticks; warning forecasts use the same delay.', '100 = native regular launch waits', '100,125,150,200'),
)


def library():
    try:
        import openpyxl
    except ImportError as error:
        raise ValueError('Spreadsheet support needs: python -m pip install -r requirements.txt') from error
    return openpyxl


def field_value(row, key):
    if key == 'boards':
        loop = row['loop']
        return f'{(loop-1)*24+1}-{min(loop*24,256)}'
    value = row
    for part in key.split('.'):
        value = value[part]
    return ('Yes' if value else 'No') if key=='random_formations' else 'stock' if value is None else value


def read_workbook(path=WORKBOOK):
    from progression import encode
    path = Path(path)
    if not path.is_file():
        raise ValueError(f'Tuning workbook missing: {path}')
    book = library().load_workbook(path, data_only=False)
    try:
        if 'Tuning' not in book.sheetnames:
            raise ValueError('Workbook needs its Tuning sheet')
        sheet = book['Tuning']
        if [sheet.cell(HEADER_ROW, i).value for i in range(1, len(COLUMNS)+1)] != [c[1] for c in COLUMNS]:
            raise ValueError('Tuning column headers changed; keep the supported columns')
        if sheet.max_column > len(COLUMNS) and any(cell.value is not None for line in sheet.iter_rows(min_row=HEADER_ROW, max_row=LAST_ROW, min_col=len(COLUMNS)+1) for cell in line):
            raise ValueError('Tuning has extra columns; only the supported settings are imported')
        rows = []
        for n in range(FIRST_ROW, LAST_ROW+1):
            row = {'center_attack_entry_max': {}}
            boards = None
            for i, (key, heading, *_rest) in enumerate(COLUMNS, 1):
                cell = sheet.cell(n, i)
                value = cell.value
                if cell.data_type == 'f':
                    raise ValueError(f'Tuning!{cell.coordinate} ({heading}): use a value, not a formula')
                if key == 'boards':
                    boards = value
                    continue
                if key=='random_formations':
                    if not isinstance(value,str)or value.strip().lower()not in('yes','no'):
                        raise ValueError(f'Tuning!{cell.coordinate} ({heading}): enter Yes or No')
                    value=value.strip().lower()=='yes'
                elif key.endswith('_seconds'):
                    if isinstance(value, str) and value.strip().lower() == 'stock':
                        value = None
                    elif type(value) not in (int, float) or not math.isfinite(value):
                        raise ValueError(f'Tuning!{cell.coordinate} ({heading}): enter seconds or stock')
                else:
                    if type(value) not in (int, float) or not math.isfinite(value) or value != int(value):
                        raise ValueError(f'Tuning!{cell.coordinate} ({heading}): enter a whole number')
                    value = int(value)
                if '.' in key:
                    parent, child = key.split('.')
                    row[parent][child] = value
                else:
                    row[key] = value
            if type(row['loop']) is not int or not 1 <= row['loop'] <= 11:
                raise ValueError(f'Tuning row {n}: Loop must be 1..11')
            if boards != field_value(row, 'boards'):
                raise ValueError(f'Tuning!B{n}: Boards is derived from Loop; expected {field_value(row, "boards")}')
            # Use the real compiler to check presets, caps and paired intervals,
            # while reporting the spreadsheet row that needs correction.
            check = dict(row, loop=1)
            try:
                encode(dict(format=4, boards_per_loop=24, stage_counter_bits=8,
                            loops=[dict(check, loop=i) for i in range(1, 12)]))
            except (ValueError, TypeError, KeyError) as error:
                raise ValueError(f'Tuning row {n} (loop {row["loop"]}): {error}') from error
            rows.append(row)
        if any(cell.value is not None for line in sheet.iter_rows(min_row=LAST_ROW+1, max_col=len(COLUMNS)) for cell in line):
            raise ValueError('Tuning has extra data rows; keep exactly eleven loop rows')
        rows.sort(key=lambda r: r['loop'])
        document = dict(format=4, boards_per_loop=24, stage_counter_bits=8, loops=rows)
        encode(document)
        return document
    finally:
        book.close()


def import_workbook(path=WORKBOOK, destination=CONFIG):
    """Validate the entire sheet before replacing the generated config."""
    document = read_workbook(path)
    destination = Path(destination)
    text = json.dumps(document, indent=2)+'\n'
    if not destination.exists() or json.loads(destination.read_text(encoding='utf-8')) != document:
        temporary = destination.with_suffix(destination.suffix+'.pending')
        temporary.write_text(text, encoding='utf-8')
        temporary.replace(destination)
    return document


def create_workbook(path, document):
    """Explicit one-time export; normal builds never overwrite the workbook."""
    from progression import encode
    encode(document)
    path = Path(path)
    if path.exists():
        raise ValueError(f'Refusing to overwrite an existing tuning workbook: {path}')
    xl = library()
    from openpyxl.comments import Comment
    from openpyxl.styles import Alignment, Font, PatternFill
    from openpyxl.worksheet.datavalidation import DataValidation
    from openpyxl.worksheet.table import Table, TableStyleInfo
    from openpyxl.utils import get_column_letter
    book = xl.Workbook()
    sheet = book.active
    sheet.title = 'Tuning'
    guide = book.create_sheet('Field guide')
    help_sheet = book.create_sheet('How to use')
    navy, teal, white = '17365D', '166B73', 'FFFFFF'
    for ws in book:
        ws.sheet_view.showGridLines = False
        ws.sheet_properties.pageSetUpPr.fitToPage = True
    sheet.sheet_view.zoomScale = 85
    sheet.sheet_properties.tabColor = teal
    sheet.merge_cells(f'A1:{get_column_letter(len(COLUMNS))}1')
    sheet['A1'] = 'GYRUSS NOVA | Progression tuning'
    sheet['A1'].font = Font(name='Calibri', size=20, bold=True, color=white)
    sheet['A1'].fill = PatternFill('solid', fgColor=navy)
    sheet.row_dimensions[1].height = 36
    sheet.merge_cells(f'A2:{get_column_letter(len(COLUMNS))}2')
    sheet['A2'] = 'Edit the blue-numbered cells, save, then run .\\build.ps1 -SkipDeployment -SkipPackageChecks. Header notes and the Field guide explain each setting.'
    sheet['A2'].font = Font(name='Calibri', size=11, color=navy)
    sheet.row_dimensions[2].height = 26
    for start, end, label in ((1,2,'BOARD RANGE'),(3,7,'MOVEMENT / FIRE'),(8,12,'ATTACKER / BULLET LIMITS'),(13,14,'SHOT BEHAVIOR'),(15,18,'HAZARD TIMING (SECONDS)'),(19,19,'BEAM WIDTH'),(20,20,'FORMATION TYPES'),(21,21,'FORMATION SPACING')):
        if start != end:
            sheet.merge_cells(start_row=3, start_column=start, end_row=3, end_column=end)
        cell = sheet.cell(3, start, label)
        cell.font = Font(name='Calibri', bold=True, color=white, size=10)
        cell.fill = PatternFill('solid', fgColor=teal)
        cell.alignment = Alignment(horizontal='center', vertical='center')
    sheet.row_dimensions[3].height = 24
    for i, (key, heading, explanation, baseline, allowed) in enumerate(COLUMNS, 1):
        letter = get_column_letter(i)
        cell = sheet.cell(HEADER_ROW, i, heading)
        cell.font = Font(name='Calibri', bold=True, color=white, size=11)
        cell.fill = PatternFill('solid', fgColor=navy)
        cell.alignment = Alignment(wrap_text=True, vertical='center', horizontal='center')
        cell.comment = Comment(f'{explanation}\n\nBaseline: {baseline}\nAllowed: {allowed}', 'Gyruss Nova')
        cell.comment.width, cell.comment.height = 420, 210
        sheet.column_dimensions[letter].width = 10 if i == 1 else 13 if i == 2 else 18
        if i > 2:
            if key=='random_formations':
                dv=DataValidation(type='list',formula1='"Yes,No"')
            elif allowed[0].isdigit() and ',' in allowed:
                dv = DataValidation(type='list', formula1='"'+allowed+'"')
            elif key.endswith('_seconds'):
                limit = 4.2075 if key.startswith('asteroid') else 8.415
                ref = f'{letter}{FIRST_ROW}'
                dv = DataValidation(type='custom', formula1=f'OR(LOWER({ref})="stock",AND(ISNUMBER({ref}),{ref}>0,{ref}<={limit}))')
            else:
                lo, hi = (100, 150 if key == 'enemy_shot_speed_max_percent' else 200) if key.endswith('_percent') else (0, 10 if key == 'enemy_bullet_max' else 13)
                dv = DataValidation(type='whole', operator='between', formula1=lo, formula2=hi)
            dv.allow_blank = False
            dv.showErrorMessage = dv.showInputMessage = True
            dv.errorStyle = 'stop'
            dv.errorTitle = 'Unsupported setting'
            dv.error = 'Allowed: '+allowed+'. Timer min/max pairs are checked together at build time.'
            dv.promptTitle = heading
            dv.prompt = (baseline+'. Allowed: '+allowed)[:255]
            sheet.add_data_validation(dv)
            dv.add(f'{letter}{FIRST_ROW}:{letter}{LAST_ROW}')
    sheet.row_dimensions[HEADER_ROW].height = 44
    for n, row in enumerate(document['loops'], FIRST_ROW):
        sheet.row_dimensions[n].height = 29
        for i, (key, *_rest) in enumerate(COLUMNS, 1):
            cell = sheet.cell(n, i, field_value(row, key))
            cell.font = Font(name='Calibri', size=12, color='1565A5' if i > 2 else '526173', bold=i == 1)
            cell.fill = PatternFill('solid', fgColor=('F1F4F8' if i <= 2 else 'FFFFFF' if n % 2 else 'EDF6FA'))
            cell.alignment = Alignment(horizontal='center', vertical='center')
            cell.number_format = '0"%"' if key.endswith('_percent') else '0.####' if key.endswith('_seconds') else 'General'
    table = Table(displayName='LoopTuning', ref=f'A{HEADER_ROW}:{get_column_letter(len(COLUMNS))}{LAST_ROW}')
    table.tableStyleInfo = TableStyleInfo(name='TableStyleMedium2', showRowStripes=True)
    sheet.add_table(table)
    sheet.freeze_panes = 'C5'
    sheet.print_title_rows = '1:4'
    sheet.print_title_cols = 'A:B'
    sheet.print_options.horizontalCentered = True
    sheet.page_setup.orientation = 'landscape'
    sheet.page_setup.paperSize = sheet.PAPERSIZE_A3
    sheet.page_setup.fitToWidth, sheet.page_setup.fitToHeight = 1, 1
    sheet.print_area = f'A1:{get_column_letter(len(COLUMNS))}{LAST_ROW}'

    guide.append(['Setting', 'What it controls', 'Baseline / units', 'Allowed values'])
    for _key, heading, explanation, baseline, allowed in COLUMNS:
        guide.append([heading, explanation, baseline, allowed])
    guide.freeze_panes = 'B2'
    guide.auto_filter.ref = f'A1:D{len(COLUMNS)+1}'
    guide.column_dimensions['A'].width = 26
    guide.column_dimensions['B'].width = 85
    guide.column_dimensions['C'].width = 48
    guide.column_dimensions['D'].width = 42
    guide.sheet_properties.tabColor = '4472C4'
    steps = (
        ('1. Edit', 'Use the Tuning tab. All twenty-one columns are together: one row per loop. Freeze panes keep Loop and Boards visible while scrolling. Filter arrows are in the headers.'),
        ('2. Understand', 'Hover over a header note, select a setting for its input hint, or use the Field guide. Enter percentages as whole numbers: type 125 for 125%, not 1.25.'),
        ('3. Set intervals', 'Use stock in both min/max cells for a hazard, or enter positive seconds in both. Minimum must not exceed maximum. Build checks catch pasted values that bypass spreadsheet validation.'),
        ('4. Save', 'Save this file as .xlsx. Keep the Tuning sheet name, column headers and eleven loop rows. Keep the derived Loop/Boards identities. Enter values directly; formulas are rejected.'),
        ('5. Build', 'From the GyrussNova project folder run: .\\build.ps1 -SkipDeployment -SkipPackageChecks. It validates this workbook, generates progression.json and assembly data, then builds the local ROM package without routine package smoke checks.'),
        ('6. Play locally', 'After a successful local build run: .\\tools\\Start-Mame.ps1. The installed MAME archive is unchanged. The existing hardware timing/deployment block still applies.'),
        ('Single editing source', 'This workbook is the editing source. progression.json is generated at build time; do not edit it separately. Markdown retains implementation notes and links here instead of duplicating editable loop tables.'),
        ('When settings change', 'Rebuild before playing. The launcher detects a saved workbook change and refuses to run a stale package. Formatting-only workbook saves also require a rebuild.'),
        ('Limits', 'Supported presets and numeric limits reflect the current implementation. Higher percentages or counts outside those limits need code work. A successful build does not establish hardware timing or arbitrary-setting safety.'),
    )
    help_sheet.append(['Step', 'Instructions'])
    for step in steps:
        help_sheet.append(step)
    help_sheet.freeze_panes = 'B2'
    help_sheet.column_dimensions['A'].width = 27
    help_sheet.column_dimensions['B'].width = 116
    help_sheet.sheet_properties.tabColor = '70AD47'
    for ws in (guide, help_sheet):
        ws.row_dimensions[1].height = 28
        for cell in ws[1]:
            cell.font = Font(name='Calibri', bold=True, color=white, size=12)
            cell.fill = PatternFill('solid', fgColor=navy)
            cell.alignment = Alignment(vertical='center')
        for line in ws.iter_rows(min_row=2):
            ws.row_dimensions[line[0].row].height = 88 if ws == guide else 58
            for cell in line:
                cell.font = Font(name='Calibri', size=11, color=navy, bold=cell.column == 1)
                cell.fill = PatternFill('solid', fgColor='EDF6FA' if cell.row % 2 == 0 else white)
                cell.alignment = Alignment(wrap_text=True, vertical='center')
    book.active = 0
    book.save(path)
    book.close()


def add_random_formations_column(source=WORKBOOK, destination=None):
    """Append the new policy without replacing existing saved tuning cells."""
    import copy
    from openpyxl.comments import Comment
    from openpyxl.worksheet.datavalidation import DataValidation
    from openpyxl.worksheet.table import TableColumn
    source=Path(source);destination=Path(destination or source)
    book=library().load_workbook(source)
    try:
        sheet=book['Tuning']
        if [sheet.cell(HEADER_ROW,i).value for i in range(1,20)]!=[('Spacing %' if c[0]=='bonus_launch_spacing_percent' else c[1])for c in COLUMNS[:19]]:
            raise ValueError('Cannot migrate an unrecognized tuning layout')
        if sheet['T4'].value is not None:
            raise ValueError('Random-formation column already exists or T is occupied')
        preserved=[[cell.value for cell in row]for row in sheet.iter_rows(min_row=4,max_row=15,max_col=19)]
        key,heading,explanation,baseline,allowed=COLUMNS[19]
        for n in range(3,16):sheet.cell(n,20)._style=copy.copy(sheet.cell(n,19)._style)
        sheet['T3']='FORMATION TYPES';sheet['T4']=heading
        sheet['T4'].comment=Comment(explanation+'\n\nBaseline: '+baseline+'\nAllowed: '+allowed,'Gyruss Nova')
        sheet['T4'].comment.width=420;sheet['T4'].comment.height=210
        for n in range(5,16):sheet.cell(n,20,'No'if sheet.cell(n,1).value==1 else'Yes')
        sheet.column_dimensions['T'].width=21
        dv=DataValidation(type='list',formula1='"Yes,No"',allow_blank=False)
        dv.showErrorMessage=dv.showInputMessage=True;dv.errorStyle='stop'
        dv.errorTitle='Unsupported setting';dv.error='Choose Yes or No.'
        dv.promptTitle=heading;dv.prompt=baseline
        sheet.add_data_validation(dv);dv.add('T5:T15')
        table=sheet.tables['LoopTuning'];table.ref='A4:T15';table.autoFilter.ref=table.ref
        table.tableColumns.append(TableColumn(id=20,name=heading));sheet.print_area='A1:T15'
        for area in('A1:S1','A2:S2'):
            sheet.unmerge_cells(area);sheet.merge_cells(area.replace('S','T'))
        sheet['A2']='Edit the blue-numbered cells, save, then run .\\build.ps1 -SkipDeployment -SkipPackageChecks. Header notes and the Field guide explain each setting.'
        guide=book['Field guide'];guide.append([heading,explanation,baseline,allowed])
        for cell in guide[21]:cell._style=copy.copy(guide.cell(20,cell.column)._style)
        guide.row_dimensions[21].height=88;guide.auto_filter.ref='A1:D21'
        for row in book['How to use']:
            for cell in row:
                if isinstance(cell.value,str):
                    cell.value=cell.value.replace('nineteen','twenty').replace('.\\build.ps1 -SkipDeployment','.\\build.ps1 -SkipDeployment -SkipPackageChecks').replace('then builds the local ROM package without routine package smoke checks','then builds the local ROM package without routine package smoke checks')
        if preserved!=[[cell.value for cell in row]for row in sheet.iter_rows(min_row=4,max_row=15,max_col=19)]:
            raise ValueError('Migration changed an existing tuning cell')
        temporary=destination.with_suffix('.pending.xlsx')
        book.save(temporary)
        add_spacing_column(temporary, temporary) # Upgrade both added policies before validating.
        temporary.replace(destination)
    finally:
        book.close()


def add_spacing_column(source=WORKBOOK, destination=None):
    """Migrate a saved workbook, preserving all unrelated values and formatting."""
    import copy
    from openpyxl.comments import Comment
    from openpyxl.worksheet.datavalidation import DataValidation
    from openpyxl.worksheet.table import TableColumn
    source=Path(source);destination=Path(destination or source)
    book=library().load_workbook(source)
    try:
        sheet=book['Tuning']
        old=[c[1] for c in COLUMNS[:-1]];old[6]='Spacing %'
        if [sheet.cell(4,i).value for i in range(1,21)]!=old or sheet['U4'].value is not None:
            raise ValueError('Cannot migrate an unrecognized spacing layout')
        preserved=[[c.value for c in row]for row in sheet.iter_rows(min_row=5,max_row=15,max_col=20)]
        for n in range(3,16):sheet.cell(n,21)._style=copy.copy(sheet.cell(n,20)._style)
        sheet['U3']='FORMATION SPACING';sheet.column_dimensions['U'].width=21
        for index in (7,21):
            key,heading,explanation,baseline,allowed=COLUMNS[index-1]
            sheet.cell(4,index,heading)
            sheet.cell(4,index).comment=Comment(explanation+'\n\nBaseline: '+baseline+'\nAllowed: '+allowed,'Gyruss Nova')
            sheet.cell(4,index).comment.width=420;sheet.cell(4,index).comment.height=210
            for dv in list(sheet.data_validations.dataValidation):
                if str(dv.sqref)==f'{sheet.cell(5,index).column_letter}5:{sheet.cell(5,index).column_letter}15':
                    sheet.data_validations.dataValidation.remove(dv)
            dv=DataValidation(type='list',formula1='"'+allowed+'"',allow_blank=False)
            dv.showErrorMessage=dv.showInputMessage=True;dv.errorStyle='stop'
            dv.errorTitle='Unsupported setting';dv.error='Allowed: '+allowed
            dv.promptTitle=heading;dv.prompt=baseline+'. Allowed: '+allowed
            sheet.add_data_validation(dv);dv.add(f'{sheet.cell(5,index).column_letter}5:{sheet.cell(5,index).column_letter}15')
            guide=book['Field guide'];row=index+1
            for j,value in enumerate((heading,explanation,baseline,allowed),1):
                guide.cell(row,j,value)._style=copy.copy(guide.cell(20,j)._style)
            guide.row_dimensions[row].height=88
        for n in range(5,16):
            sheet.cell(n,21,100);sheet.cell(n,21).number_format='0"%"'
        table=sheet.tables['LoopTuning'];table.ref='A4:U15';table.autoFilter.ref=table.ref
        table.tableColumns[6].name=COLUMNS[6][1]
        table.tableColumns.append(TableColumn(id=21,name=COLUMNS[20][1]))
        sheet.print_area='A1:U15';book['Field guide'].auto_filter.ref='A1:D22'
        for area in('A1:T1','A2:T2'):
            if area in sheet.merged_cells:sheet.unmerge_cells(area);sheet.merge_cells(area.replace('T','U'))
        for row in book['How to use']:
            for cell in row:
                if isinstance(cell.value,str):cell.value=cell.value.replace('All twenty columns','All twenty-one columns')
        if preserved!=[[c.value for c in row]for row in sheet.iter_rows(min_row=5,max_row=15,max_col=20)]:
            raise ValueError('Spacing migration changed an existing tuning value')
        pending=destination.with_suffix('.pending.xlsx');book.save(pending)
        read_workbook(pending)
        pending.replace(destination)
    finally:book.close()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument('--export', type=Path, help='Create a new workbook from generated JSON; refuses to overwrite')
    group.add_argument('--import-settings', action='store_true', help='Validate workbook and generate JSON without building')
    group.add_argument('--add-random-column', type=Path, metavar='OUTPUT', help='Append the random-formation column to a saved copy, preserving existing tuning cells')
    group.add_argument('--add-spacing-column', type=Path, metavar='OUTPUT', help='Append regular formation spacing and expand chance spacing presets, preserving saved values')
    args = parser.parse_args()
    if args.add_spacing_column:
        add_spacing_column(destination=args.add_spacing_column)
        print('Added Formation spacing column:',args.add_spacing_column)
    elif args.add_random_column:
        add_random_formations_column(destination=args.add_random_column)
        print('Added Random formations column:',args.add_random_column)
    elif args.export:
        create_workbook(args.export, json.loads(CONFIG.read_text()))
        print('Created', args.export)
    elif args.import_settings:
        import_workbook()
        print('Validated workbook and generated progression.json')
    else:
        read_workbook()
        print('PASS tuning workbook: eleven loops, all settings valid')


if __name__ == '__main__':
    main()
