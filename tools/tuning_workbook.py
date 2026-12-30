"""One editable workbook for all loop settings; validate before generating JSON."""
from __future__ import annotations
import argparse
from copy import deepcopy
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
    ('beam_width_max_percent', 'Beam width max %', 'Randomly choose endpoint distance from stock up to this cap at the same radius. This measures chord distance, not angle. Whole angular units round the cap down. Both endpoints, sweep and collisions use the chosen width; no extra sprites.', '100 = stock endpoint distance', 'Integer 100..250'),
    ('random_formations', 'Random formations', 'Yes picks four different planets per wave, then a formation and direction for each. Death or a new wave resets the choices. This applies to combat and bonus waves.', 'No = original planet sequence; Yes = randomized formation types', 'Yes,No'),
    ('formation_launch_spacing_percent', 'Formation spacing %', 'Wait between successive regular formation enemies, including secondary streams. Wider spacing changes gaps along the path, not path size or movement speed. May lengthen a group. Delays saturate at 255 ticks; warning forecasts use the same delay.', '100 = native regular launch waits', '100,125,150,200'),
    ('center_armor_percent', 'Center armor %', 'Chance of green armor on first settling in the center.', '100 = all eligible ships', 'Whole number 0..100'),
    ('formation_shot_spread_max_percent', 'Formation spread max %', 'Aim variation during formation entry.', '100 = stock aiming', 'Integer 100..200'),
    ('formation_fire_percent', 'Formation fire %', 'Incoming group firing opportunities.', '100 = 10 opportunities per 128 frames', '100,110,120,130'),
    ('formation_shot_speed_max_percent', 'Formation shot speed max %', 'Bullet speed during entry.', '100 = stock stage bullet speed', 'Integer 100..150'),
    ('include_enemy_formations', 'Include enemy formations in chance stage', 'Mix in regular formations.', 'No = bonus formations only', 'Yes,No'),
)

# Keep the original layout importable when changing the player-facing layout.
LEGACY_HEADINGS = tuple(column[1] for column in COLUMNS)
PLAYER_HELP = {
    'center_armor_percent': ('Green armor chance %',
        'Each ordinary ship rolls once when it first reaches the center or starts there. Bright green ships turn dark green on the first hit and return to their normal color on the second. Each hit earns 50 points while parked or 100 while flying, including the third hit that destroys the ship. Three flying hits earn 300 points. Returning from a dive never restores armor.',
        'Enter 50 for a one-in-two chance per ship. Enter 0 to disable armor or 100 to armor every eligible ship. Incoming groups and bonus targets stay vulnerable to one hit.'),
    'loop': ('Trip through all planets',
        'One trip through all six planets, with three combat stages and one chance stage per planet. Keep these row numbers.',
        'Trip 1 covers stages 1-24; trip 2 covers stages 25-48. Each row controls that whole trip.'),
    'boards': ('Stage numbers',
        'The overall stage numbers that use this row. Filled in from the trip number; leave this column alone.',
        '25-48 means the settings take effect on stage 25 and stay in effect through stage 48.'),
    'formation_speed_percent': ('Incoming group speed %',
        'How quickly enemies follow their entry formation paths. Higher values run the same movement, turns and launch countdowns faster, keeping the same path size. Also used on chance stages.',
        '150 runs a route in about two-thirds of its original time. It also shortens the time between launches unless you increase the gap setting.'),
    'enemy_speed_percent': ('Independent enemy speed %',
        'How quickly enemies move and turn when they are outside the scripted incoming-group movement. The original difficulty setting still affects their underlying speed.',
        '150 runs the same movement updates 50% faster. It does not speed up your ship or enemy bullets.'),
    'formation_fire_percent': ('Formation firing frequency %',
        'Firing opportunities while an enemy follows its incoming formation path. Cooldowns, aim and the shared bullet limit still apply. Chance stages stay silent.',
        '110 gives an incoming ship 11 opportunities every 128 frames. A ship leaving the group immediately uses the regular frequency.'),
    'formation_shot_speed_max_percent': ('Formation bullet speed: max %',
        'Maximum speed of bullets launched while following a formation path. Each bullet keeps its launch speed when the ship leaves the formation.',
        'At 125 each incoming ship fires bullets between the original stage speed and about 1.25 times that speed.'),
    'enemy_fire_percent': ('Regular firing frequency %',
        'Firing opportunities for enemies outside the incoming formation, including ring attackers. Cooldowns, aim and the shared bullet limit still apply.',
        '100 gives 10 firing opportunities per 128 enemy frames; 130 gives 13. That is 30% more opportunities, not a guarantee of 30% more bullets. Nova 100 already exceeds original Gyruss by 25%.'),
    'bonus_speed_percent': ('Chance-stage extra speed %',
        'An additional speed multiplier on the bonus (chance) stage, where enemies do not shoot. Multiply this by Incoming group speed to get the total chance-stage movement rate.',
        'Incoming 125 with Chance 150 gives 187.5% of original movement speed. Set this to 100 to use Incoming group speed without an extra multiplier.'),
    'bonus_launch_spacing_percent': ('Within chance group: gap %',
        'The wait between enemies launching within a chance-stage group. Higher values spread enemies out along the same path. The incoming/chance speed settings also affect how fast that wait counts down.',
        'At 100% movement speeds, 200 doubles a 10-tick launch wait to 20 ticks. Zero waits stay zero; very long waits stop at 255 ticks.'),
    'center_attack_max': ('Attackers from rings: max',
        'Limit on ordinary attackers released from the parked enemy rings. Applies after entry ends and also limits all three during-entry settings. It is a ceiling, not a requested enemy count; shared slots can mean fewer attackers.',
        '4 allows up to four ring attackers at once; 0 stops new ring attacks but incoming groups still move. 12 is the effective maximum; legacy 13 also means 12. The asteroid has its own reserved slot.'),
    'center_attack_entry_max.3_warps': ('During entry: 3 warps max',
        'Limit on attackers leaving the parked rings while groups are still entering on a stage showing 3 WARPS. It does not limit the incoming group itself. Also limited by Attackers from rings: max.',
        '0 lets groups enter without new ring attacks. 2 permits up to two ring attackers at once, with replacements after they finish.'),
    'center_attack_entry_max.2_warps': ('During entry: 2 warps max',
        'The same during-entry ring-attacker limit for a stage showing 2 WARPS. Existing attackers finish normally; incoming groups are not counted as ring attackers.',
        'If this is 5 but Attackers from rings: max is 3, at most three ring attackers are allowed during entry.'),
    'center_attack_entry_max.1_warp': ('During entry: 1 warp max',
        'The same during-entry ring-attacker limit for the 1 WARP/survival stage. When all entry groups have launched, the overall ring-attacker limit applies.',
        '2 allows two at once. If one finishes and its slot becomes free, another may launch; this does not mean only two attacks in the whole stage.'),
    'enemy_bullet_max': ('Enemy bullets on screen: max',
        'Maximum number of live enemy bullets. Other game rules can keep the number lower. This does not change your shots or how fast bullets travel. Chance-stage enemies never fire.',
        '4 allows at most four enemy bullets at once; 0 prevents new enemy shots. Increasing firing frequency cannot exceed this limit.'),
    'enemy_shot_speed_max_percent': ('Regular bullet speed: max %',
        'Bullets fired outside formation entry get a random speed between the original stage speed and this maximum.',
        '100 uses original speed every time; 150 lets individual bullets range from original speed to about 1.5 times as fast. Not every bullet uses the maximum.'),
    'formation_shot_spread_max_percent': ('Formation aim variation: max %',
        'Applies only while a ship follows its incoming formation route. Once it leaves the route, it uses column P. Chance stages still have no enemy fire.',
        'Try 125 here and 200 in P. Formation shots scatter up to a quarter of the native half-angle. Tighter shots can be more accurate.'),
    'enemy_shot_spread_max_percent': ('Regular aim variation: max %',
        'Controls sideways scatter outside incoming formations, including dives from the center. Column Q sets formation aim. 100 keeps original aiming, including aiming ahead of your ship. Higher values scatter aim farther to either side; they do not add bullets.',
        'If the original firing half-angle were 10 degrees, 150 would add at most 5 degrees left or right; 200 would add at most 10. The actual original angle depends on the stage.'),
    'asteroid_interval_min_seconds': ('Asteroid wait: min seconds',
        'Lower end of the random wait from one asteroid appearance to the next. A new combat stage also chooses an initial wait. Use stock in both asteroid cells for original timing.',
        'Min 2 and max 3 choose a target wait of 2-3 combat seconds. This is measured from appearance to appearance, not from when the previous asteroid disappears.'),
    'asteroid_interval_max_seconds': ('Asteroid wait: max seconds',
        'Upper end of the asteroid wait. Must be at least the minimum. Active hazards and other game rules can delay the actual appearance; READY and planet travel do not count as combat time.',
        'Min 2 and max 2 target a fixed 2-second wait, rounded to a game tick. A busy game can delay it. Both cells stock restore original timing; the largest numeric wait is 4.2075 seconds.'),
    'beam_interval_min_seconds': ('Beam wait: min seconds',
        'Lower end of the random wait between beam-enemy appearances. A new combat stage also chooses an initial wait. Use stock in both beam cells for original timing.',
        'Min 4 and max 6 choose a target wait of 4-6 combat seconds between appearances. A smaller pair asks for more frequent appearances when the game permits them.'),
    'beam_interval_max_seconds': ('Beam wait: max seconds',
        'Upper end of the beam wait. Must be at least the minimum. An active beam, occupied object slots or other game rules can delay the next appearance; the timer never forces a spawn.',
        'Min 4 and max 4 target a fixed 4-second wait, rounded to two-frame ticks. Both cells stock restore original timing; the largest numeric wait is 8.415 seconds.'),
    'beam_width_max_percent': ('Beam endpoint gap: max %',
        'Maximum distance between the two beam endpoints, relative to the original gap. Each appearance randomly chooses a gap from original width up to this maximum. The sweep and collisions follow that width.',
        '100 keeps the original gap. 200 allows about twice the gap. At 250 the widest possible gap is about 248% because angles round down to whole steps.'),
    'include_enemy_formations': ('Include enemy formations in chance stage',
        'With random groups enabled, each drawn planet except Earth has a 50% chance to use its regular formation. Earth keeps its bonus formations. All groups have ten targets and cannot fire.',
        'Yes mixes both pools. No keeps bonus formations only. Ordered waves keep their original sequence.'),
    'random_formations': ('Random incoming group types',
        'Yes picks four different planets per wave, then a formation and direction for each. Death or a new wave resets the choices. This applies to combat and bonus waves.',
        'Either Earth formation rules out both Earth shapes for the rest of the wave. No keeps the planet sequence and the fixed two-warps sweep.'),
    'formation_launch_spacing_percent': ('Within combat group: gap %',
        'The wait between enemies launching within a regular combat group, including both streams of a split group. Higher values spread enemies along the same route and may make the group take longer to enter.',
        'At Incoming group speed 100, 150 turns a 10-tick launch wait into 15 ticks. At Incoming 150, that 15-tick wait takes roughly the original real time. This spaces enemies within one group, not whole formations.'),
}
COLUMNS = tuple((key, *PLAYER_HELP[key][:2], baseline, allowed)
                for key, _heading, _explanation, baseline, allowed in COLUMNS)
UNGROUPED_COLUMNS = COLUMNS
LEGACY_BY_KEY = dict(zip((c[0] for c in UNGROUPED_COLUMNS), LEGACY_HEADINGS))
GROUPS = (
    ('STAGES', ('loop', 'boards')),
    ('FORMATIONS', ('formation_speed_percent', 'formation_launch_spacing_percent',
        'bonus_speed_percent', 'bonus_launch_spacing_percent', 'random_formations', 'include_enemy_formations')),
    ('RING ATTACKERS', ('enemy_speed_percent', 'center_attack_max',
        'center_attack_entry_max.3_warps', 'center_attack_entry_max.2_warps',
        'center_attack_entry_max.1_warp')),
    ('ENEMY FIRING', ('enemy_fire_percent', 'formation_fire_percent',
        'enemy_shot_speed_max_percent', 'formation_shot_speed_max_percent',
        'enemy_shot_spread_max_percent', 'formation_shot_spread_max_percent', 'enemy_bullet_max')),
    ('ASTEROIDS', ('asteroid_interval_min_seconds', 'asteroid_interval_max_seconds')),
    ('BEAMS', ('beam_interval_min_seconds', 'beam_interval_max_seconds', 'beam_width_max_percent')),
    ('ARMOR', ('center_armor_percent',)),
)
COLUMNS = tuple(next(c for c in UNGROUPED_COLUMNS if c[0] == key)
                for _name, keys in GROUPS for key in keys)
SLOWDOWN_MARKER = ' [SLOWDOWN RISK >100%]'
SLOWDOWN_RISKS = {
    'formation_speed_percent': (
        'Above 100%, extra complete movement updates increase CPU work. At 125% an extra update occurs every fourth frame; at 150%, every second frame. Controlled actor-cost and original-clock trials exceed the frame budget. This also multiplies chance-stage speed.',
        'docs/POOL_SPEED_BUDGET.md'),
    'bonus_speed_percent': (
        'Multiplies Incoming group speed on chance stages. With Incoming at 100%, recorded chance peaks rose from 15.087 ms at 100% to 18.666 ms at 125% and 19.335 ms at 150%, above the 16.500 ms frame budget.',
        'docs/SPEED_BUDGET_CEILING.md'),
    'enemy_speed_percent': (
        'Higher values add complete independent-enemy movement updates. Recorded regular peaks were 19.621 ms at 125% and 21.321 ms at 150%, above the 16.500 ms frame budget; reduced attacker/bullet admission still failed.',
        'docs/INDEPENDENT_ENEMY_SPEED.md'),
}
COLUMNS = tuple((key, heading + (SLOWDOWN_MARKER if key in SLOWDOWN_RISKS else ''), *rest)
                for key, heading, *rest in COLUMNS)


# Earlier grouped sheets ended with beams, then optional armor and formation aim.
_by_key = {c[0]: c for c in COLUMNS}
BEFORE_MIX = tuple(c for c in COLUMNS if c[0] != 'include_enemy_formations')
BOOLEAN_KEYS = {'random_formations', 'include_enemy_formations'}
SHARED_FIRE_COLUMNS = BEFORE_MIX[:12] + tuple(_by_key[key] for key in (
    'enemy_fire_percent', 'enemy_bullet_max', 'enemy_shot_speed_max_percent',
    'enemy_shot_spread_max_percent', 'formation_shot_spread_max_percent')) + BEFORE_MIX[19:]
PREVIOUS_GROUPED_COLUMNS = tuple(c for c in SHARED_FIRE_COLUMNS if c[0] != 'formation_shot_spread_max_percent') + (
    next(c for c in COLUMNS if c[0] == 'formation_shot_spread_max_percent'),)


def last_tuning_row(sheet):
    """Nova stops after four trips. A populated legacy tail requires all eleven."""
    playable_end = FIRST_ROW + 3
    for row in sheet.iter_rows(min_row=playable_end+1, max_row=LAST_ROW):
        if any(cell.value is not None for cell in row):
            return LAST_ROW
    return playable_end


def workbook_columns(sheet):
    """Recognize complete layouts before interpreting any numeric cells."""
    size = max((cell.column for line in sheet.iter_rows(min_row=HEADER_ROW, max_row=LAST_ROW)
                for cell in line if cell.value is not None), default=0)
    if size > len(COLUMNS):
        raise ValueError('Tuning has extra columns; only the supported settings are imported')
    if size in (21, 22, 23, 25, len(COLUMNS)):  # Only complete versions, including both new fields together.
        for layout in (COLUMNS, BEFORE_MIX, SHARED_FIRE_COLUMNS, PREVIOUS_GROUPED_COLUMNS, UNGROUPED_COLUMNS):
            if size > len(layout) or (layout is COLUMNS and size != len(COLUMNS)):
                continue
            for i, (key, heading, *_rest) in enumerate(layout[:size], 1):
                names = {heading, LEGACY_BY_KEY[key], PLAYER_HELP[key][0]}
                if key == 'enemy_fire_percent':
                    names.add('Enemy firing frequency %')
                if key == 'enemy_shot_speed_max_percent':
                    names.add('Enemy bullet speed: max %')
                if key == 'enemy_shot_spread_max_percent':
                    names.add('Enemy aim variation: max %')
                if sheet.cell(HEADER_ROW, i).value not in names:
                    break
            else:
                return layout[:size]
    raise ValueError('Tuning column headers changed; keep a supported grouped or original layout')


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
    return ('Yes' if value else 'No') if key in BOOLEAN_KEYS else 'stock' if value is None else value


def read_workbook(path=WORKBOOK):
    from progression import encode, slot_limits
    movers,bullets=slot_limits()
    excess=[]
    path = Path(path)
    if not path.is_file():
        raise ValueError(f'Tuning workbook missing: {path}')
    book = library().load_workbook(path, data_only=False)
    try:
        if 'Tuning' not in book.sheetnames:
            raise ValueError('Workbook needs its Tuning sheet')
        sheet = book['Tuning']
        columns = workbook_columns(sheet)
        last = last_tuning_row(sheet)
        rows = []
        for n in range(FIRST_ROW, last+1):
            row = {'center_attack_entry_max': {}}
            boards = None
            for i, (key, heading, *_rest) in enumerate(columns, 1):
                cell = sheet.cell(n, i)
                value = cell.value
                if cell.data_type == 'f':
                    raise ValueError(f'Tuning!{cell.coordinate} ({heading}): use a value, not a formula')
                if key == 'boards':
                    boards = value
                    continue
                if key in BOOLEAN_KEYS:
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
                if key=='enemy_bullet_max' or key=='center_attack_max' or key.startswith('center_attack_entry_max.'):
                    ceiling=bullets if key=='enemy_bullet_max' else movers
                    if value>ceiling and not (key!='enemy_bullet_max' and movers==12 and value==13):
                        excess.append(f'Tuning!{cell.coordinate} ({heading}) {value} exceeds {ceiling}')
                if '.' in key:
                    parent, child = key.split('.')
                    row[parent][child] = value
                else:
                    row[key] = value
            row.setdefault('include_enemy_formations', False)
            row.setdefault('center_armor_percent', 0)  # Pre-armor workbooks retain one-hit play.
            row.setdefault('formation_fire_percent', row['enemy_fire_percent'])
            row.setdefault('formation_shot_speed_max_percent', row['enemy_shot_speed_max_percent'])
            row.setdefault('formation_shot_spread_max_percent', row['enemy_shot_spread_max_percent'])
            if type(row['loop']) is not int or not 1 <= row['loop'] <= 11:
                raise ValueError(f'Tuning row {n}: Loop must be 1..11')
            if boards != field_value(row, 'boards'):
                raise ValueError(f'Tuning!B{n}: Stage numbers is derived from the trip number; expected {field_value(row, "boards")}')
            # Use the real compiler to check presets, caps and paired intervals,
            # while reporting the spreadsheet row that needs correction.
            if excess:
                continue  # Collect all offending cells before rejecting the workbook.
            check = dict(row, loop=1)
            try:
                encode(dict(format=4, boards_per_loop=24, stage_counter_bits=8,
                            loops=[dict(check, loop=i) for i in range(1, 12)]))
            except (ValueError, TypeError, KeyError) as error:
                raise ValueError(f'Tuning row {n} (loop {row["loop"]}): {error}') from error
            rows.append(row)
        if any(cell.value is not None for line in sheet.iter_rows(min_row=LAST_ROW+1, max_col=len(COLUMNS)) for cell in line):
            raise ValueError('Tuning has extra data rows; keep four or eleven complete loop rows')
        if excess:
            raise ValueError("capacity/slots.json limits exceeded. " + " | ".join(excess))
        rows.sort(key=lambda r: r['loop'])
        if len(rows) == 4:
            if [row['loop'] for row in rows] != [1, 2, 3, 4]:
                raise ValueError('Four-row Tuning sheets must contain trips 1 through 4')
            # Keep the fixed eleven-profile ROM layout for the 8-bit counter.
            rows.extend(dict(deepcopy(rows[3]), loop=i) for i in range(5, 12))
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


def set_validations(sheet, columns, last=LAST_ROW):
    """Build each input rule at its current column, including timer references."""
    from openpyxl.worksheet.datavalidation import DataValidation
    from openpyxl.utils import get_column_letter
    sheet.data_validations.dataValidation.clear()
    for i, (key, heading, _explanation, baseline, allowed) in enumerate(columns, 1):
        if key in ('loop', 'boards'):
            continue
        letter = get_column_letter(i)
        if key in BOOLEAN_KEYS:
            dv = DataValidation(type='list', formula1='"Yes,No"')
        elif key == 'beam_width_max_percent':
            dv = DataValidation(type='whole', operator='between', formula1=100, formula2=250)
        elif key == 'center_armor_percent':
            dv = DataValidation(type='whole', operator='between', formula1=0, formula2=100)
        elif allowed[0].isdigit() and ',' in allowed:
            dv = DataValidation(type='list', formula1='"'+allowed+'"')
        elif key.endswith('_seconds'):
            limit = 4.2075 if key.startswith('asteroid') else 8.415
            ref = f'{letter}{FIRST_ROW}'
            dv = DataValidation(type='custom', formula1=f'OR(LOWER({ref})="stock",AND(ISNUMBER({ref}),{ref}>0,{ref}<={limit}))')
        else:
            lo, hi = (100, 150 if key.endswith('_shot_speed_max_percent') else 200) if key.endswith('_percent') else (0, 10 if key == 'enemy_bullet_max' else 13)
            dv = DataValidation(type='whole', operator='between', formula1=lo, formula2=hi)
        dv.allow_blank = False
        dv.showErrorMessage = dv.showInputMessage = True
        dv.errorStyle = 'stop'
        dv.errorTitle = 'Unsupported setting'
        dv.error = 'Allowed: '+allowed+'. Timer min/max pairs are checked together at build time.'
        dv.promptTitle = PLAYER_HELP[key][0][:32]
        dv.prompt = (baseline+'. Allowed: '+allowed)[:255]
        sheet.add_data_validation(dv)
        dv.add(f'{letter}{FIRST_ROW}:{letter}{last}')


def group_headings(sheet):
    from copy import copy
    from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
    for area in list(sheet.merged_cells.ranges):
        if area.min_row == area.max_row == 3:
            sheet.unmerge_cells(str(area))
    for cell in sheet[3]:
        cell.value = None
    last = last_tuning_row(sheet)
    start = 1
    for n, (name, keys) in enumerate(GROUPS):
        end = start+len(keys)-1
        color = ('166B73', '385A8A')[n % 2]
        sheet.merge_cells(start_row=3, start_column=start, end_row=3, end_column=end)
        cell = sheet.cell(3, start, name)
        cell.font = Font(name='Calibri', bold=True, color='FFFFFF', size=12)
        cell.fill = PatternFill('solid', fgColor=color)
        cell.alignment = Alignment(horizontal='center', vertical='center')
        for row in sheet.iter_rows(min_row=HEADER_ROW, max_row=last, min_col=start, max_col=end):
            for cell in row:
                if cell.row == HEADER_ROW:
                    cell.fill = PatternFill('solid', fgColor=color)
                border = copy(cell.border)
                border.left = Side(style='medium', color=color) if cell.column == start else Side()
                border.right = Side(style='medium', color=color) if cell.column == end else Side()
                cell.border = border
        start = end+1
    sheet.row_dimensions[3].height = 28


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
    for i, (key, heading, explanation, baseline, allowed) in enumerate(COLUMNS, 1):
        letter = get_column_letter(i)
        cell = sheet.cell(HEADER_ROW, i, heading)
        cell.font = Font(name='Calibri', bold=True, color=white, size=11)
        cell.fill = PatternFill('solid', fgColor=navy)
        cell.alignment = Alignment(wrap_text=True, vertical='center', horizontal='center')
        cell.comment = Comment(f'{explanation}\n\nBaseline: {baseline}\nAllowed: {allowed}', 'Gyruss Nova')
        cell.comment.width, cell.comment.height = 420, 210
        sheet.column_dimensions[letter].width = 10 if i == 1 else 13 if i == 2 else 18
    set_validations(sheet, COLUMNS)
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
        ('1. Edit', 'Use the Tuning tab. All twenty-three columns are together: one row per loop. Freeze panes keep Loop and Boards visible while scrolling. Filter arrows are in the headers.'),
        ('2. Understand', 'Hover over a header note, select a setting for its input hint, or use the Field guide. Enter percentages as whole numbers: type 125 for 125%, not 1.25.'),
        ('3. Set intervals', 'Use stock in both min/max cells for a hazard, or enter positive seconds in both. Minimum must not exceed maximum. Build checks catch pasted values that bypass spreadsheet validation.'),
        ('4. Save', 'Save this file as .xlsx. Keep the Tuning sheet name, column headers and four or eleven loop rows. Keep the derived Loop/Boards identities. Enter values directly; formulas are rejected.'),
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
    explain_workbook(book)
    book.active = 0
    book.save(path)
    book.close()


def explain_workbook(book):
    """Update labels/help only; never assign to a saved tuning value."""
    from copy import copy
    from openpyxl.comments import Comment
    from openpyxl.styles import Alignment
    from openpyxl.utils import get_column_letter

    sheet, guide, instructions = (book[name] for name in ('Tuning', 'Field guide', 'How to use'))
    columns = workbook_columns(sheet)
    sheet['A2'] = 'Edit blue values. Read Field guide for gameplay examples. Enter 125 for 125%. Save, then run .\\build.ps1 -SkipDeployment -SkipPackageChecks.'
    sheet.row_dimensions[HEADER_ROW].height = 90
    table = sheet.tables['LoopTuning']
    if not table.tableColumns:
        table._initialise_columns()
    for i, (key, heading, explanation, baseline, allowed) in enumerate(columns, 1):
        example = PLAYER_HELP[key][2]
        risk = ''
        if key in SLOWDOWN_RISKS:
            reason, evidence = SLOWDOWN_RISKS[key]
            risk = f'\n\nSLOWDOWN RISK above 100%: {reason}\nEvidence: {evidence}'
        cell = sheet.cell(HEADER_ROW, i, heading)
        cell.comment = Comment(f'{explanation}\n\nExample: {example}\n\nBaseline: {baseline}\nAllowed: {allowed}{risk}', 'Gyruss Nova')
        cell.comment.width, cell.comment.height = 540, 470 if risk else 340
        sheet.column_dimensions[get_column_letter(i)].width = 20 if i <= 2 else 30 if risk else 25
        table.tableColumns[i-1].name = heading
        for dv in sheet.data_validations.dataValidation:
            if f'{get_column_letter(i)}{FIRST_ROW}' in dv:
                dv.promptTitle = PLAYER_HELP[key][0][:32]
                dv.prompt = (example + ' Allowed: ' + allowed)[:255]
        for j, value in enumerate((heading, explanation+ risk, baseline, allowed, example), 1):
            cell = guide.cell(i+1, j, value)
            if j == 5:
                cell._style = copy(guide.cell(i+1, 2)._style)
        guide.row_dimensions[i+1].height = 240 if risk else 116
    guide['A1'], guide['B1'], guide['C1'], guide['D1'], guide['E1'] = (
        'Setting', 'What you will notice in gameplay', 'What 100 / stock means',
        'Allowed values', 'Example: what the value does')
    guide['E1']._style = copy(guide['B1']._style)
    for letter, width in (('A', 33), ('B', 68), ('C', 44), ('D', 35), ('E', 75)):
        guide.column_dimensions[letter].width = width
    guide.auto_filter.ref = f'A1:E{len(COLUMNS)+1}'
    for cell in guide[1]:
        cell.alignment = Alignment(wrap_text=True, vertical='center')
    guide.row_dimensions[1].height = 34
    if columns == COLUMNS:
        group_headings(sheet)
    instructions['B2'] = 'Use Tuning: one row per trip through all six planets (24 stages). The first two columns identify the stages; edit the blue values in the other columns. Controls are grouped by gameplay topic in the new layout; see the column map below.'
    instructions['B3'] = 'Read Field guide for a gameplay explanation and example of every column. Header notes also include examples. Type 125 for 125%, not 1.25. The documentation at docs/PROGRESSION_TUNING.md has examples to try one change at a time.'
    instructions['B5'] = 'Save as .xlsx. Keep the Tuning sheet name, column headers and four or eleven trip rows. Leave Trip through all planets and Stage numbers unchanged. Enter values directly; formulas are rejected.'
    extra = (
        ('Slowdown-risk titles', 'SLOWDOWN RISK >100% marks Incoming group speed, Chance-stage extra speed and Independent enemy speed. Higher rates add movement updates and recorded tests exceed the frame budget. These are measured risks, not a guarantee of visible slowdown in every scene. Unmarked controls are not certified safe; 100% movement already misses some regular-combat deadlines. See header notes and docs/PROGRESSION_TUNING.md for evidence.'),
        ('Words used here', 'Group/formation = enemies entering along a shared path. Rings = enemies parked near the center. Chance stage = the bonus round where enemies do not shoot. Original/stock = original Gyruss behavior at that stage/difficulty. Warps = the 3 WARPS, 2 WARPS or 1 WARP combat-stage caption, not the trip number.'),
        ('Speed versus enemy gaps', 'Speed is how fast enemies travel along their route. Within-group gap is the wait before the next enemy in that SAME formation launches, not a fixed pixel distance. At Incoming 150, Within combat group: gap 150 roughly preserves the original real-time launch wait. The route stays the same size.'),
        ('Between whole formations', 'There is no spreadsheet control for the wait between whole formations. The native release rules and available slots determine when the next group launches. Warnings overlap the outgoing group and add no launch wait; about two seconds is a preview target, not a guaranteed pause. Within-group gaps can affect how long a formation takes to enter.'),
        ('Chance speed multiplies', 'Chance-stage total speed = Incoming group speed x Chance-stage extra speed / 100. Example: 125 x 150 / 100 = 187.5%. The within-group launch waits count down on that faster clock too; music, points and planet travel do not use this multiplier.'),
        ('Enemy firing and aim', 'Each pair lists regular enemies first and incoming formations second. N/O set firing opportunities, P/Q set bullet speed caps and R/S set aim variation. T limits bullets from both groups combined. Chance stages have no enemy fire.'),
        ('Example values are not presets', 'Examples explain individual controls; they have not changed your saved settings. Try one cell at a time, save, rebuild and compare the same stage. A supported value is not a hardware-performance approval.'),
    )
    for label in instructions['A']:
        if label.value == 'Firing has three controls':
            label.value = 'Enemy firing and aim'
    for title, text in extra:
        row = next((n for n in range(2, instructions.max_row+1) if instructions.cell(n, 1).value == title), instructions.max_row+1)
        for j, value in enumerate((title, text), 1):
            instructions.cell(row, j, value)._style = copy(instructions.cell(3, j)._style)
        instructions.row_dimensions[row].height = 80
    if columns == COLUMNS:
        row = next((n for n in range(2, instructions.max_row+1) if instructions.cell(n, 1).value == 'Grouped column map'), instructions.max_row+1)
        instructions.cell(row, 1, 'Grouped column map')._style = copy(instructions.cell(3, 1)._style)
        instructions.cell(row, 2, 'A-B Stages; C-H Formations (C incoming speed, D combat gap, E chance extra speed, F chance gap, G random types, H mix regular groups into chance stages), I-M Ring attackers, N-T Enemy firing (regular and formation pairs, then shared bullet limit), U-V Asteroids, W-Y Beams, Z Green armor chance. Earlier copies used a different column order; all saved values are preserved by setting name.')._style = copy(instructions.cell(3, 2)._style)
        instructions.row_dimensions[row].height = 80


def clarify_workbook(source=WORKBOOK, destination=None):
    """Preserve all tuning cells while refreshing the player-facing wording."""
    import shutil
    source = Path(source)
    destination = Path(destination or source)
    expected = read_workbook(source)
    book = library().load_workbook(source)
    pending = destination.with_suffix('.pending.xlsx')
    try:
        before = [[c.value for c in row] for row in book['Tuning'].iter_rows(
            min_row=FIRST_ROW, max_row=LAST_ROW, max_col=len(COLUMNS))]
        explain_workbook(book)
        after = [[c.value for c in row] for row in book['Tuning'].iter_rows(
            min_row=FIRST_ROW, max_row=LAST_ROW, max_col=len(COLUMNS))]
        if after != before:
            raise ValueError('Help update changed a saved tuning cell')
        book.save(pending)
        if read_workbook(pending) != expected:
            raise ValueError('Help update changed the imported settings')
        if destination.resolve() == source.resolve():
            backup = ROOT / 'build/workbook-migrations/before-plain-language-labels.xlsx'
            backup.parent.mkdir(parents=True, exist_ok=True)
            if not backup.exists():
                shutil.copy2(source, backup)
        pending.replace(destination)
    finally:
        book.close()
        if pending.exists():
            pending.unlink()


def group_workbook(source=WORKBOOK, destination=None):
    """Move entire setting columns together; verify their imported meaning."""
    from copy import copy
    import shutil
    from openpyxl.formula.translate import Translator
    from openpyxl.utils import get_column_letter
    source, destination = Path(source), Path(destination or source)
    expected = read_workbook(source)
    book = library().load_workbook(source)
    pending = destination.with_suffix('.pending.xlsx')
    try:
        sheet = book['Tuning']
        old_columns = workbook_columns(sheet)
        last = last_tuning_row(sheet)
        while len(old_columns) < len(COLUMNS):
            from openpyxl.worksheet.table import TableColumn
            index = len(old_columns) + 1
            # Append missing legacy fields before moving the columns together by key.
            new = UNGROUPED_COLUMNS[index-1]
            letter = get_column_letter(index)
            table = sheet.tables['LoopTuning']
            table.ref = f'A4:{letter}{last}'
            if table.autoFilter:
                table.autoFilter.ref = table.ref
            table.tableColumns.append(TableColumn(id=index, name=new[1]))
            for n in (1, 2):
                for area in list(sheet.merged_cells.ranges):
                    if area.min_row == area.max_row == n and area.min_col == 1:
                        sheet.unmerge_cells(str(area))
                sheet.merge_cells(f'A{n}:{letter}{n}')
            sheet.print_area = f'A1:{letter}{last}'
            for n in range(HEADER_ROW, last+1):
                value = new[1] if n == HEADER_ROW else expected['loops'][int(sheet.cell(n, 1).value)-1][new[0]]
                if n > HEADER_ROW and new[0] in BOOLEAN_KEYS:
                    value = 'Yes' if value else 'No'
                cell = sheet.cell(n, index, value)
                cell._style = copy(sheet.cell(n, 3)._style)
                if n > HEADER_ROW:
                    cell.number_format = 'General' if new[0] in BOOLEAN_KEYS else '0"%"'
            guide = book['Field guide']
            for i in range(1, 6):
                guide.cell(index+1, i)._style = copy(guide.cell(index, i)._style)
            old_columns += (new,)
        old_positions = {column[0]: i for i, column in enumerate(old_columns, 1)}
        saved = {key: [copy(sheet.cell(n, i)) for n in range(HEADER_ROW, last+1)]
                 for key, i in old_positions.items()}
        table = sheet.tables['LoopTuning']
        old_table_columns = {column[0]: copy(table.tableColumns[i]) for i, column in enumerate(old_columns)}
        positions = {old_positions[column[0]]: i for i, column in enumerate(COLUMNS, 1)}
        if table.autoFilter:
            for rule in table.autoFilter.filterColumn:
                rule.colId = positions[rule.colId+1]-1
        for sort_state in (table.sortState, table.autoFilter.sortState if table.autoFilter else None):
            if sort_state:
                for condition in sort_state.sortCondition:
                    from openpyxl.worksheet.cell_range import CellRange
                    span = CellRange(condition.ref)
                    if span.min_col != span.max_col:
                        raise ValueError('Cannot move a sort spanning multiple setting columns')
                    old = f'{get_column_letter(span.min_col)}{span.min_row}'
                    new = f'{get_column_letter(positions[span.min_col])}{span.min_row}'
                    condition.ref = Translator('='+condition.ref, origin=old).translate_formula(new)[1:]
        table.tableColumns = []
        for i, (key, heading, *_rest) in enumerate(COLUMNS, 1):
            for n, original in enumerate(saved[key], HEADER_ROW):
                cell = sheet.cell(n, i, original.value)
                cell._style = copy(original._style)
                cell.comment = copy(original.comment)
                cell.hyperlink = copy(original.hyperlink)
            column = old_table_columns[key]
            column.id, column.name = i, heading
            table.tableColumns.append(column)
            sheet.cell(HEADER_ROW, i, heading)
        set_validations(sheet, COLUMNS, last)
        explain_workbook(book)
        book.save(pending)
        if read_workbook(pending) != expected:
            raise ValueError('Grouping changed a saved tuning value')
        if destination.resolve() == source.resolve():
            backup = ROOT / 'build/workbook-migrations/before-grouped-controls.xlsx'
            backup.parent.mkdir(parents=True, exist_ok=True)
            if not backup.exists():
                shutil.copy2(source, backup)
        pending.replace(destination)
    finally:
        book.close()
        if pending.exists():
            pending.unlink()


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
        if [sheet.cell(HEADER_ROW,i).value for i in range(1,20)]!=[('Spacing %' if i==7 else name) for i,name in enumerate(LEGACY_HEADINGS[:19],1)]:
            raise ValueError('Cannot migrate an unrecognized tuning layout')
        if sheet['T4'].value is not None:
            raise ValueError('Random-formation column already exists or T is occupied')
        preserved=[[cell.value for cell in row]for row in sheet.iter_rows(min_row=4,max_row=15,max_col=19)]
        key,heading,explanation,baseline,allowed=UNGROUPED_COLUMNS[19]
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
        old=list(LEGACY_HEADINGS[:-1]);old[6]='Spacing %'
        if (any(sheet.cell(4,i).value not in (old[i-1], UNGROUPED_COLUMNS[i-1][1]) for i in range(1,21))
                or sheet['U4'].value is not None):
            raise ValueError('Cannot migrate an unrecognized spacing layout')
        preserved=[[c.value for c in row]for row in sheet.iter_rows(min_row=5,max_row=15,max_col=20)]
        for n in range(3,16):sheet.cell(n,21)._style=copy.copy(sheet.cell(n,20)._style)
        sheet['U3']='FORMATION SPACING';sheet.column_dimensions['U'].width=21
        for index in (7,21):
            key,heading,explanation,baseline,allowed=UNGROUPED_COLUMNS[index-1]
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
        table.tableColumns[6].name=UNGROUPED_COLUMNS[6][1]
        table.tableColumns.append(TableColumn(id=21,name=UNGROUPED_COLUMNS[20][1]))
        sheet.print_area='A1:U15';book['Field guide'].auto_filter.ref='A1:D22'
        for area in('A1:T1','A2:T2'):
            if area in sheet.merged_cells:sheet.unmerge_cells(area);sheet.merge_cells(area.replace('T','U'))
        for row in book['How to use']:
            for cell in row:
                if isinstance(cell.value,str):cell.value=cell.value.replace('All twenty columns','All twenty-one columns')
        if preserved!=[[c.value for c in row]for row in sheet.iter_rows(min_row=5,max_row=15,max_col=20)]:
            raise ValueError('Spacing migration changed an existing tuning value')
        explain_workbook(book)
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
    group.add_argument('--clarify-labels', type=Path, metavar='OUTPUT', help='Update labels and gameplay examples without changing saved settings; use the workbook path to update in place')
    group.add_argument('--group-settings', type=Path, metavar='OUTPUT', help='Group related setting columns, preserving saved values; use the workbook path to update in place')
    args = parser.parse_args()
    if args.group_settings:
        group_workbook(destination=args.group_settings)
        print('Grouped controls without changing settings:', args.group_settings)
    elif args.clarify_labels:
        clarify_workbook(destination=args.clarify_labels)
        print('Updated player-facing labels and gameplay examples:', args.clarify_labels)
    elif args.add_spacing_column:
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
