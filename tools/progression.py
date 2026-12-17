"""Author the hardware-sized loop tuning table; no ROM inputs or binary patches."""
from __future__ import annotations
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT/'src/gyruss-nova/asm/progression.json'
TABLE = ROOT/'src/gyruss-nova/asm/progression/table.asm'
DENSITY_TABLE = TABLE.with_name('density.asm')
DENSITY_KEYS = {'center_attack_max','center_attack_entry_max','enemy_bullet_max'}
ENTRY_PHASES = ('3_warps','2_warps','1_warp')
VECTOR_CODES = {100:0,125:1,150:2}
FIRE_CODES = {100:0,110:1,120:2,130:3}
BONUS_SPEED_CODES = {100:0,125:1,150:2,175:3}
BONUS_SPACING_CODES = {100: 0, 125: 1}
ENEMY_QUARTERS=tuple(0x4fd2+16*i for i in (3,3,4,5,0,0,6,6,6,6,6,6,7,7,7,7,7,7))
DESTINATIONS = (0x905e,0x90ae,0x90de,0x92ae,0x911e,0x909e,0x908e,
                0x907e,0x912e,0x91de,0x901e,0x914e,0x920e,0x92de,0x92ee)

def encode(document):
    if set(document) != {'format','boards_per_loop','stage_counter_bits','loops'} or (
            document['format'],document['boards_per_loop'],document['stage_counter_bits']) != (3,24,8):
        raise ValueError('Progression requires the native24-board cycle and8-bit stage counter')
    rows = document['loops']
    if len(rows) != 11:
        raise ValueError('Exactly11 loop rows cover native boards1..256')
    values = []
    for i, row in enumerate(rows, 1):
        if set(row) != {'loop','formation_speed_percent','enemy_speed_percent','enemy_fire_percent',
                        'bonus_speed_percent','bonus_launch_spacing_percent'} | DENSITY_KEYS or row['loop'] != i:
            raise ValueError('Progression loop rows must be consecutive1..11')
        try:
            for key in ('formation_speed_percent','enemy_speed_percent','enemy_fire_percent','bonus_speed_percent','bonus_launch_spacing_percent'):
                if type(row[key])is not int:raise TypeError('Percentage must be an integer')
            BONUS_SPACING_CODES[row['bonus_launch_spacing_percent']]
            values.append(VECTOR_CODES[row['formation_speed_percent']] |
                          VECTOR_CODES[row['enemy_speed_percent']] << 2 |
                          FIRE_CODES[row['enemy_fire_percent']] << 4 |
                          BONUS_SPEED_CODES[row['bonus_speed_percent']] << 6)
        except (KeyError, TypeError) as error:
            raise ValueError('Unreviewed vector, firepower or bonus timing preset') from error
    encode_density(document) # Reject unsupported density values before assembly.
    return bytes(values)

def encode_density(document):
    """Bounded admission masks; no per-enemy scan or new moving records.

    Reserve one native slot first, then up to three private slots, then the
    remaining nine native slots. The sum is the requested total0..13. Native
    formation/special ownership may reduce availability further.
    """
    values=[]
    for row in document['loops']:
        total=row['center_attack_max']; entry=row['center_attack_entry_max']
        shots=row['enemy_bullet_max']
        if (type(total)is not int or not 0<=total<=13 or type(entry)is not dict or
                set(entry)!=set(ENTRY_PHASES) or any(type(v)is not int or not 0<=v<=13 for v in entry.values()) or
                type(shots)is not int or not 0<=shots<=10):
            raise ValueError('Density controls require center_attack_max0..13, three integer entry caps0..13, and enemy_bullet_max0..10')
        # Three entry policies followed by the settled/post-entry policy.
        # Chance stages never release center attackers; their phase selects the
        # fourth row solely to preserve spacing/shot caches for other callers.
        for limit in (*(min(total,entry[p]) for p in ENTRY_PHASES),total):
            extra=min(max(limit-1,0),3)
            values.extend((limit-extra | (0x40 if row['bonus_launch_spacing_percent']==125 else 0), extra, shots))
    return bytes(values)

def parse_table(text):
    """Validate all eleven Markdown rows; never infer or round a preset."""
    rows=[]
    for line in text.splitlines():
        cells=[v.strip()for v in line.split('|')[1:-1]]
        if len(cells)!=12 or not cells[0].isdigit():continue
        loop=int(cells[0]);start=(loop-1)*24+1;end=min(loop*24,256)
        if cells[1]!=f'{start}-{end}':
            raise ValueError('Invalid board range in Markdown table')
        rows.append(dict(loop=loop,formation_speed_percent=int(cells[2]),
                         enemy_speed_percent=int(cells[3]),enemy_fire_percent=int(cells[4]),
                         bonus_speed_percent=int(cells[5]),bonus_launch_spacing_percent=int(cells[6]),
                         center_attack_max=int(cells[7]),
                         center_attack_entry_max=dict(zip(ENTRY_PHASES,map(int,cells[8:11]))),
                         enemy_bullet_max=int(cells[11])))
    document=dict(format=3,boards_per_loop=24,stage_counter_bits=8,loops=rows)
    encode(document)
    return document

def import_table():
    document=parse_table((ROOT/'docs/PROGRESSION_TUNING.md').read_text(encoding='utf-8'))
    CONFIG.write_text(json.dumps(document,indent=2)+'\n',encoding='utf-8')
    return document

def generate():
    document=json.loads(CONFIG.read_text(encoding='utf-8'))
    values = encode(document)
    density=encode_density(document)
    density_text=('; Generated by tools/progression.py; native slots|spacing, extra slots, enemy shots.\n'+
                  '; Per loop:3-warps entry,2-warps entry,1-warp entry,settled/chance.\n'+
                  ''.join('    DB '+','.join(f'${v:02X}'for v in density[i:i+3])+f' ; Loop{i//12+1} '+('3-warps','2-warps','1-warp','settled/chance')[(i//3)%4]+'\n'for i in range(0,len(density),3)))
    if not DENSITY_TABLE.exists()or DENSITY_TABLE.read_text()!=density_text:
        DENSITY_TABLE.write_text(density_text)
    previous = re.search(r'NOVA_TITLE_SUM_BALANCE:\s+DB \$([0-9A-F]{2})',
                         TABLE.read_text() if TABLE.exists() else '')
    balance = int(previous[1],16) if previous else 0
    text = ('; Generated by tools/progression.py from progression.json. Do not edit.\n'
            '    DB '+','.join(f'${value:02X}' for value in values)+'\n'
            'NOVA_TITLE_SUM_BALANCE:\n'
            f'    DB ${balance:02X} ; Unread412D: preserve native title sum40A0..419F=1B.\n'
            '    DEFS $4131-$,$00\n    ASSERT $ == $4131\n')
    if not TABLE.exists() or TABLE.read_text() != text:
        TABLE.write_text(text, encoding='utf-8')
    return values

def balance_source(chips):
    """Two-pass source compensation, retaining native loops and failure branches.

    Adjust dead0C97, unused profile-tail412D and discarded low-ROM read5FB0.
    Keep native title057F's fixed ADD E5 and JP NZ4876. No profile can read
    412D: the eight-bit board counter selects only the eleven bytes4122..412C;
    the replaced native parameter record is aliased to42CD in both slots.
    Any other failed native check remains a build failure.
    """
    main = bytearray(b''.join(chips[f'gyrussk.{i}'] for i in (1,2,3)))
    score_changed=False
    if (ROOT/'src/gyruss-nova/asm/scoring/score-apply.asm').exists():
        from score_width import balance
        score_changed=balance(main)
    from survival import active,compensation,replace_db
    extra=compensation(main) if active(main) else {}
    changes = {0xc97:(main[0xc97]+0x31-sum(main[0xbc0:0xcc0])) & 255}
    main[0xc97] = changes[0xc97]
    changes[0x412d] = (main[0x412d]+0x1b-sum(main[0x40a0:0x41a0])) & 255
    main[0x412d] = changes[0x412d]
    changes[0x5fb0] = (main[0x5fb0]-main[0]-sum(main)) & 255
    changed = any(chips['gyrussk.2'][a-0x2000]!=v for a,v in extra.items())
    if changed:replace_db(ROOT/'src/gyruss-nova/asm/chips/gyrussk_2.asm',extra)
    for address, value in changes.items():
        if chips[f'gyrussk.{address//0x2000+1}'][address % 0x2000] == value:
            continue
        path = TABLE if address == 0x412d else ROOT/f'src/gyruss-nova/asm/chips/gyrussk_{address//0x2000+1}.asm'
        source = path.read_text()
        pattern = (r'(NOVA_TITLE_SUM_BALANCE:\s+DB \$)[0-9A-F]{2}' if address == 0x412d else
                   r'(NOVA_CHALLENGE_SUM_BALANCE:\s+DB \$)[0-9A-F]{2}' if address == 0xc97
                   else r'(DB \$45,\$96,\$3A,\$)[0-9A-F]{2}(,\$00,\$3E,\$5A)')
        source, count = re.subn(pattern, lambda m:m[1]+f'{value:02X}'+(m[2] if address == 0x5fb0 else ''), source)
        if count != 1:
            raise ValueError('Missing audited checksum compensation source')
        path.write_text(source)
        changed = True
    sub_changed=False
    if (ROOT/'src/gyruss-nova/asm/capacity/payload.asm').exists():
        from capacity import balance_sub
        sub_changed=balance_sub(chips['gyrussk.9'])
    return changed or score_changed or sub_changed

def profile_for_board(board, document):
    if not 1 <= board <= 256:
        raise ValueError('The native stage counter supports boards1..256 before wrapping')
    return encode(document)[(board-1)//24]

def validate_image(main):
    values = encode(json.loads(CONFIG.read_text(encoding='utf-8')))
    if main[0x4122:0x412d] != values or main[0x412e:0x4131] != bytes(3):
        raise ValueError('Compiled loop profile differs from progression.json')
    if main[0x41e3:0x41e7] != bytes.fromhex('cd42cd42'):
        raise ValueError('Reclaimed parameter record4122 must alias the identical42CD record')
    # Every original row used the same record for phases1 and2. The selector
    # now uses four bytes/row and caps its phase to1, preserving all15 writes.
    pairs = ((0x232a,0x42be),(0x42cd,0x42cd),(0x2c37,0x2c46),
             (0x4338,0x4364),(0x437f,0x437f),(0x438e,0x438e),
             (0x4ada,0x4ada),(0x43e5,0x4419),(0x396d,0x396d),
             (0x397c,0x397c),(0x39a2,0x39a2),(0x4428,0x4428),
             (0x4437,0x4437),(0x4465,0x2073),(0x2082,0x2082),
             (0x2091,0x2091),(0x20a0,0x20a0),(0x20af,0x20af),(0x20af,0x20af))
    if main[0x41df:0x422b] != b''.join(p.to_bytes(2,'little') for row in pairs for p in row):
        raise ValueError('Compressed native parameter pointers changed')
    if main[0x417e:0x4181] != bytes.fromhex('870087') or main[0x418e:0x4194] != bytes.fromhex('3e010034ebd7'):
        raise ValueError('Compressed native parameter row/phase selector changed')
    encoded=bytes(((address & 0xf0) | ((address >> 8)-0x90)) for address in DESTINATIONS)
    if main[0x41c4:0x41d3] != encoded:
        raise ValueError('Native parameter destination order changed')
    for address, expected in ((0x41a6,'cdb0a6'),
                              (0x0e2f,'cdd341'),
                              (0x41d3,'d511ffffcd9441d11605ffc9'),
                              (0x549e,'af00320a9b3e40320f9bc30756'),
                              (0x26e2,'3aae91a7c27131cdb32bc3812d'),
                              (0x4ecb,'21c09dc3db4e01020408102040800000'),
                              (0x335a,'c360a60000000000'),
                              (0xbdc,'21409d000000c3db4e'),
                              (0xbbc,'cddc0b3a0094c380a6'),
                              (0xbe9,'3aae91a77ec8473aad9e8778f0cb3fcb3f80c9')):
        if main[address:address+len(bytes.fromhex(expected))] != bytes.fromhex(expected):
            raise ValueError(f'Progression runtime hook changed at{address:04X}')
    if main[0x44a2:0x44c6]!=b''.join(v.to_bytes(2,'little')for v in ENEMY_QUARTERS):
        raise ValueError('Native enemy-index to quarter-ROM mapping changed')
    return ['Relative progression:11 exact100%-baseline profiles; stage-prepared native-relative entry/enemy vectors; Nova-relative100/110/120/130 fire schedules; shared100/125/150/175 chance clock; native fixed100 vector and chance-fire veto retained']

if __name__ == '__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--import-table',action='store_true')
    if parser.parse_args().import_table:import_table()
    generate()
