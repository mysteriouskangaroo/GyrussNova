"""Author the hardware-sized loop tuning table; no ROM inputs or binary patches."""
from __future__ import annotations
import json
import re
from encounter_tuning import KEYS as ENCOUNTER_KEYS, encode as encode_encounter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT/'src/gyruss-nova/asm/progression.json'
TABLE = ROOT/'src/gyruss-nova/asm/progression/table.asm'
DENSITY_TABLE = TABLE.with_name('density.asm')
DENSITY_KEYS = {'center_attack_max','center_attack_entry_max','enemy_bullet_max','random_formations','include_enemy_formations'}
ENTRY_PHASES = ('3_warps','2_warps','1_warp')
VECTOR_CODES = {100:0,125:1,150:2}
FIRE_CODES = {100:0,110:1,120:2,130:3}
BONUS_SPEED_CODES = {100:0,125:1,150:2,175:3}
SPACING_CODES = {100: 0, 125: 1, 150: 2, 200: 3}
BONUS_SPACING_CODES = SPACING_CODES
SLOTS = CONFIG.parent/'capacity/slots.json'

def slot_limits(path=None):
    settings=json.loads((path or SLOTS).read_text(encoding='utf-8-sig'))
    if not isinstance(settings,dict) or set(settings)!={'ordinary_movers','enemy_bullets'}:
        raise ValueError('capacity/slots.json requires ordinary_movers and enemy_bullets')
    for field,lo,hi in (('ordinary_movers',10,12),('enemy_bullets',1,10)):
        if type(settings[field]) is not int or not lo<=settings[field]<=hi:
            raise ValueError(f'capacity/slots.json: {field} must be an integer {lo}..{hi}')
    return settings['ordinary_movers'],settings['enemy_bullets']

CENTER_PRIVATE_SLOTS = 2
CENTER_ORDINARY_MAX = 12 # Ten native records plus two private; dedicated asteroid is the thirteenth.
SPACING_TABLE_OFFSET = 124 # Six packed bytes in the existing eight-byte boot padding.
SPACING_FEATURE={'regular_key':'formation_launch_spacing_percent','chance_key':'bonus_launch_spacing_percent',
                 'presets':[100,125,150,200],'runtime_rom':[0x1ea0,0x1ee5],
                 'packed_ram':[0x9f96,0x9f9c],'overflow':'saturate_255','native_zero_wait':'unchanged'}
SPACING_RUNTIME = bytes.fromhex('c5cdc21e180779a7faa01e1801c1280ffe027e28043004cb3fcb3f86d09fc97ec900e5cddb0d21959f2cd63030fbfee87e38040f0f0f0f473aae91a77828020f0fe603e1c9')

def validate_spacing(main,feature):
    if feature!=SPACING_FEATURE:raise ValueError('Unreviewed launch-spacing allocation')
    if (main[0x1ea0:0x1ee5]!=SPACING_RUNTIME or
        main[0x27ff:0x2809]!=bytes.fromhex('cdc250f5cdc21e4ff1c9') or
        main[0x53f5:0x53fd]!=bytes.fromhex('cd54040e80c38435')):
        raise ValueError('Bounded launch-spacing helper changed')
    return ['Independent regular/chance spacing100/125/150/200: six packed bytes in existing132-byte boot table; native paths/vectors untouched; byte waits saturate255; original zero waits unchanged']

ENEMY_QUARTERS=tuple(0x4fd2+16*i for i in (3,3,4,5,0,0,6,6,6,6,6,6,7,7,7,7,7,7))
DESTINATIONS = (0x905e,0x90ae,0x90de,0x92ae,0x911e,0x909e,0x908e,
                0x907e,0x912e,0x91de,0x901e,0x914e,0x920e,0x92de,0x92ee)
# Native zero bullet allowances made the first phase of these records silent.
# The ordinary chance-stage veto remains separate.
REGULAR_FIRE_ALLOWANCES = {0x2330:4, 0x43eb:8, 0x446b:8}
# Row 0 originally disabled fire by its slot count. Match its normal
# second phase's off-time now that all regular phases allow fire.
# At DIP 8 the enabled/disabled adjustments are +16/-16. Keep both
# byte counters in range even at the final row, shared by rows 17/18.
REGULAR_FIRE_WINDOWS = {0x232c:30, 0x20b0:255-16, 0x20b1:16}
REGULAR_FIRE_FIELDS = {**REGULAR_FIRE_ALLOWANCES, **REGULAR_FIRE_WINDOWS}
CLOCK_FEATURE={'vector_scale_percent':100,'entry_mode':'whole_native_updates',
               'enemy_mode':'whole_native_updates','chance_mode':'entry_times_bonus',
               'clock_ram':[0x9e40,0x9e4c],'fire_frame':'real','native_credit_state_sum':0xe6}

def movement_rates():
    # Entry code occupies bits 1..0, Bonus code bits 7..6. Two rotates
    # put both into a single index. Regular play uses the 100% Bonus column.
    # A whole route tick costs 16 units. All supported products are exact.
    table=bytearray(12)
    for entry,i in VECTOR_CODES.items():
        for bonus,j in BONUS_SPEED_CODES.items():
            rate,left=divmod(16*entry*bonus,100*100)
            if left or rate>48:
                raise ValueError('Movement rate must fit three exact ticks per video frame')
            table[4*i+j]=rate
    return bytes(table)

def fire_min_rates():
    """Transpose the four optional-phase masks into eight frame blocks."""
    masks = (0x11, 0x13, 0x33, 0x37)
    rates = []
    for block in range(8):
        allowed = [bool(mask & (1 << block)) for mask in masks]
        threshold = allowed.index(True) if any(allowed) else len(masks)
        if allowed != [code >= threshold for code in range(len(masks))]:
            raise ValueError('Extra firing opportunities must increase with rate')
        rates.append(threshold << 4)  # 40 is above every encoded rate.
    return bytes(rates)


def fast_independent(document=None):
    if document is None:
        document=json.loads(CONFIG.read_text())
    return any(profile & 0x0c for profile in encode(document))


def movement_policy(document=None):
    """Select one engine for the whole cartridge. Fire bits never change it."""
    if document is None:
        document=json.loads(CONFIG.read_text())
    profiles=encode(document)
    return 'formation' if any(profile & 0xcf for profile in profiles) else 'native'


def fast_chance(document=None):
    if document is None:
        document=json.loads(CONFIG.read_text())
    return any(profile & 0xc0 for profile in encode(document))


def compiled_actor_target(document=None):
    # All supported profiles dispatch each actor once.
    return 0x4905

def count_code(policy):
    return {'native':'212e9234c3f60b00000000',
            'formation':'212e92343a00903cc3bba6'}[policy]

def validate_motion_clock(main,feature):
    if feature!=CLOCK_FEATURE:raise ValueError('Unreviewed motion geometry/clock allocation')
    policy=movement_policy()
    frame={'native':'3a009432409e','formation':'cd804f000000'}
    guards={0x2339:frame[policy]+'af322e9232419e',
            0x235e:'c5cd'+compiled_actor_target().to_bytes(2,'little').hex(),
            0x1efb:count_code(policy),0x2525:'2816',0x253d:'c3ec0bf7' if policy=='formation' else 'c3bba6f7',
            0x2bb3:'3a409e47ddae0f4fe60bc0cb512804cd5a33c0',
            0x2622:'3a409ecdc80b',
            0x267d:'3a409ec3c80b',
            0x26e9:'3a409ec3c80b',
            0x4f70:'dd21d24f21009cc5cd00a6c110f9c9',
            0x4f80:'3a009432409e3aae91a73a2d9b572002e6030707e60f21bc0bcf21429ecd80a67ae60cc610c380a6',
            0x036f:'cd5d33',0x335d:'af322c9bc9',
            0x0bbc:movement_rates().hex(),
            0x0bc8:'47ddae0f4fe603c079e60c2809fe08ca8a2dd0c3c22bcdc62bc38a2d000000',
            0x275b:'3a0094ddae0f47e603c2164fcb50cc8a2dcdb32bcd164f',
            0x27e0:'dd7e084721439e96dd7708cac826d078a7c8dd3408cdc826c3cf2600000000' if policy=='formation' else '78fe02c2e9a6dd7e0fa9e603cae9a6c5cd164fc10c79320094cd5b27c359a6',
            0x26d5:'dd7e07a7ccef26dd3507cd164f',
            0x3ca9:'29300119'*6+'d1c9',
            0x3d02:'4fcb78200afd9603f20f3ded44bad0d921449ed9c3ef2b',
            0x3166:'cdf64ecde226c359a6',
            0x0bec:'dd7e00fefed83cc22a25dd7e0ac3f008',
            0x08ed:'c01808fe01cacf26c34025cdd209',0x2543:'cf26',
            0x21a6:'cd0e1f',0x2d01:'cd0e1fcd5531',
            0x3155:'fd360208fd7e00070707e60681fd7701c9',
            0x3346:'c3164faf322d9b0608cd704fc3db9a',0x4f11:'3e01c37053',
            0x3171:'3a0d960f3aad9e8fc34c52',0x524c:'e68118a2',
            0x51f2:'ca812d3a419eddbe0ac8cd3f4fc37c31'}
    if fast_chance():
        guards.update({
            0x27e0:'dd7e084721439e96dd7708cac826d0ed444f78a7c8afdd770841c34ba60000',
            0x2978:'cd53a6cdb32bcd9629',
            0x3166:'3dc4f64ec3f64e78cd9949',
        })
    if fast_independent():
        guards.update({
            0x0120:'02',  # Native turn increment used by the single-pass curve.
            0x2628:'cda3a6dd7705381478878787ddcb07462002ed44dd8601dd7701c900',
            0x2661:'cda3a6dd7705ca83267887ddcb07462802ed44dd8601dd7701cdcb4e',
            0x4641:'cded4e',
            0x4713:'dd7e08cded4e2834dd7e073d05280187fd8603fd7703cd4247dd7e0806fcfe0c'
                   '300206fefd7e0280fd7702fd7706c9dd7e093dc24b30c3d0470000cf',
            0x478f:'dd7e07a7201e21ed47dd3406dd7e06cffeff200bdd3505283bafdd77063ec0dd'
                   '77013e05cda6a6dd770700000000000000',
            0x4ed3:'3a479efe02cae04ecd24191816dd7e003c20f5cd2419afc36d464fcda6a6dd770879c9',
        })
    for a,s in guards.items():
        if main[a:a+len(bytes.fromhex(s))]!=bytes.fromhex(s):
            raise ValueError(f'Motion clock/native-size guard changed at{a:04X}')
    if fast_chance():
        return ['Single-pass movement with 1..3 Chance increments, real-frame fire and one final render']
    if fast_independent():
        return ['Single-pass independent movement with native increments, distance-based turns and one real-frame fire check. Entry policy '+policy]
    if policy=='formation':
        return ['Single-pass formations: timed steps through turns, native independent movement, poses and fire once per real frame']
    return ['Geometry-preserving motion: immutable100% native vectors; combined straight entry steps with exact timer, turn and paint boundaries; Entry times Bonus for chance; one real-frame firing opportunity; retired9E40..4B state only']

def armor_thresholds(document):
    # Use the full byte for probability, with an explicit unconditional endpoint.
    values = bytearray()
    for row in document['loops']:
        pct = row['center_armor_percent']
        if type(pct) is not int or not 0 <= pct <= 100:
            raise ValueError('Green armor chance must be a whole number from 0 to 100')
        values.append(255 if pct == 100 else (256*pct+50)//100)
    return bytes(values)


def encode(document):
    if set(document) != {'format','boards_per_loop','stage_counter_bits','loops'} or (
            document['format'],document['boards_per_loop'],document['stage_counter_bits']) != (4,24,8):
        raise ValueError('Progression requires the native24-board cycle and8-bit stage counter')
    rows = document['loops']
    if len(rows) != 11:
        raise ValueError('Exactly11 loop rows cover native boards1..256')
    values = []
    for i, row in enumerate(rows, 1):
        if set(row) != {'loop','formation_speed_percent','enemy_speed_percent','enemy_fire_percent','formation_fire_percent',
                        'bonus_speed_percent','bonus_launch_spacing_percent','formation_launch_spacing_percent','center_armor_percent'} | DENSITY_KEYS | ENCOUNTER_KEYS or row['loop'] != i:
            raise ValueError('Progression loop rows must be consecutive1..11')
        try:
            for key in ('formation_speed_percent','enemy_speed_percent','enemy_fire_percent','formation_fire_percent','bonus_speed_percent','bonus_launch_spacing_percent','formation_launch_spacing_percent'):
                if type(row[key])is not int:raise TypeError('Percentage must be an integer')
            FIRE_CODES[row['formation_fire_percent']]
            SPACING_CODES[row['bonus_launch_spacing_percent']]
            SPACING_CODES[row['formation_launch_spacing_percent']]
            values.append(VECTOR_CODES[row['formation_speed_percent']] |
                          VECTOR_CODES[row['enemy_speed_percent']] << 2 |
                          FIRE_CODES[row['enemy_fire_percent']] << 4 |
                          BONUS_SPEED_CODES[row['bonus_speed_percent']] << 6)
        except (KeyError, TypeError) as error:
            raise ValueError('Unreviewed vector, firepower or bonus timing preset') from error
    armor_thresholds(document)
    encode_density(document) # Reject unsupported density values before assembly.
    return bytes(values)

def split_firing(rows):
    return any(row['formation_fire_percent'] != row['enemy_fire_percent'] for row in rows)


def encode_density(document, limits=None):
    """Bounded admission masks; no per-enemy scan or new moving records.

    Reserve one native slot first, then the enabled private slots, then
    the remaining native slots. The asteroid is always separate.
    """
    movers,bullets=limits or slot_limits()
    private=movers-10
    split_fire = split_firing(document['loops'])
    values=[]
    for row in document['loops']:
        if type(row['random_formations'])is not bool:
            raise ValueError('Random formations must be a boolean')
        if type(row['include_enemy_formations']) is not bool:
            raise ValueError('Include enemy formations in chance stage must be a boolean')
        total=row['center_attack_max']; entry=row['center_attack_entry_max']
        shots=row['enemy_bullet_max']
        if (type(total)is not int or not 0<=total<=13 or type(entry)is not dict or
                set(entry)!=set(ENTRY_PHASES) or any(type(v)is not int or not 0<=v<=13 for v in entry.values()) or
                type(shots)is not int or not 0<=shots<=10):
            raise ValueError('Density controls require center_attack_max0..13, three integer entry caps0..13, and enemy_bullet_max0..10')
        # Only the full ordinary pool supports the historical 13 = 12 alias.
        if max(total,*entry.values()) > (13 if movers==12 else movers) or shots>bullets:
            raise ValueError(f"Loop {row['loop']} exceeds compiled slots ({movers} ordinary movers, {bullets} enemy bullets)")
        values.extend((total | shots<<4,entry['3_warps'] | entry['2_warps']<<4,
                       entry['1_warp'] | (FIRE_CODES[row['formation_fire_percent']] << 4 if split_fire else 0) |
                       (0x40 if row['include_enemy_formations'] else 0) |
                       (0x80 if row['random_formations'] else 0)))
        values.extend(encode_encounter(row))
    # Fourteen native/private prefix pairs, then existing boot-copy padding.
    for n in range(14):
        effective=min(n,movers)
        extra=min(max(effective-1,0),private)
        values.append((effective-extra) | extra<<4)
    # Each loop uses one nibble: regular spacing code0..3, chance code0..3.
    # Eleven nibbles fit six existing padding bytes. No table/stack growth.
    for i in range(0,11,2):
        pair=0
        for j,row in enumerate(document['loops'][i:i+2]):
            code=SPACING_CODES[row['formation_launch_spacing_percent']] | SPACING_CODES[row['bonus_launch_spacing_percent']]<<2
            pair |= code<<(4*j)
        values.append(pair)
    return bytes(values)+bytes(132-len(values))

def generate():
    from tuning_workbook import import_workbook
    document=import_workbook()
    from survival import replace_db
    for number in (2,3):
        replace_db(ROOT/f'src/gyruss-nova/asm/chips/gyrussk_{number}.asm',
                   {address:value for address,value in REGULAR_FIRE_FIELDS.items() if address//0x2000+1==number})
    values = encode(document)
    armor = TABLE.with_name('armor.asm')
    armor_text = ('; Generated center armor thresholds, one byte per 24 boards. FF is always.\n'
                  '    DB '+','.join(f'${v:02X}' for v in armor_thresholds(document))+'\n')
    if not armor.exists() or armor.read_text() != armor_text:
        armor.write_text(armor_text)
    density=encode_density(document)
    density_text=('; Generated format4: three packed density bytes and seven encounter bytes per loop.\n'+
                  ''.join('    DB '+','.join(f'${v:02X}'for v in density[i:i+10])+f' ; Loop{i//10+1}\n'for i in range(0,110,10))+
                  '    DB '+','.join(f'${v:02X}'for v in density[110:])+' ; Prefix map, six packed spacing bytes, two boot padding bytes.\n')
    if not DENSITY_TABLE.exists()or DENSITY_TABLE.read_text()!=density_text:
        DENSITY_TABLE.write_text(density_text)
    previous = re.search(r'NOVA_TITLE_SUM_BALANCE:\s+DB \$([0-9A-F]{2})',
                         TABLE.read_text() if TABLE.exists() else '')
    balance = int(previous[1],16) if previous else 0
    text = ('; Generated by tools/progression.py from progression.json. Do not edit.\n'
            '    DB '+','.join(f'${value:02X}' for value in values)+'\n'
            'NOVA_TITLE_SUM_BALANCE:\n'
            f'    DB ${balance:02X} ; Unread412D: preserve native title sum40A0..419F=1B.\n'
            '    DW $A1E4 ; Text ID44, second bonus heading row.\n'
            '    DEFS $4131-$,$00\n    ASSERT $ == $4131\n')
    if not TABLE.exists() or TABLE.read_text() != text:
        TABLE.write_text(text, encoding='utf-8')
    from encounter_tuning import generate as generate_encounter, spread_coefficient, speed_coefficient
    # Elide the selector and its table when all eleven pairs match.
    formation = bytes(spread_coefficient(r, 'formation_shot_spread_max_percent') for r in document['loops'])
    split = formation != density[4:110:10]
    rows = document['loops']
    split_fire = split_firing(rows)
    (TABLE.parent / 'formation-fire-policy.asm').write_text(
        f'PROG_SPLIT_FIRE EQU {int(split_fire)}\n')
    speeds = bytes(speed_coefficient(r, 'formation_shot_speed_max_percent') for r in rows)
    split_speed = speeds != density[3:110:10]
    folder = TABLE.parent.parent / 'encounter'
    (folder / 'formation-speed.asm').write_text(
        '; Generated formation bullet speed coefficients in loop order.\n' +
        ('    DB '+','.join('$%02X' % v for v in speeds)+'\n' if split_speed else ''))
    (folder / 'spread-policy.asm').write_text(
        '; Generated from regular and formation shot settings.\n'
        f'TUNE_SPLIT_SPEED EQU {int(split_speed)}\n'
        f'TUNE_SPLIT_AIM EQU {int(split)}\n')
    (folder / 'formation-aim.asm').write_text(
        '; Generated formation aim coefficients in loop order.\n' +
        ('    DB '+','.join(f'${v:02X}' for v in formation)+'\n' if split else ''))
    generate_encounter()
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
    #1581 derives the credit/start state from24C1..25C0.25B0 is the
    # deliberately dead immediate of LD B,n, replacing native ADD A,1.
    # Preserve the native arithmetic/dispatch and canonical E6 sum.
    changes = {0x25b0:(main[0x25b0]+0xe6-sum(main[0x24c1:0x25c1]))&255,
               0xc97:(main[0xc97]+0x31-sum(main[0xbc0:0xcc0])) & 255}
    main[0x25b0]=changes[0x25b0]
    main[0xc97] = changes[0xc97]
    changes[0x412d] = (main[0x412d]+0x1b-sum(main[0x40a0:0x41a0])) & 255
    main[0x412d] = changes[0x412d]
    changes[0x5fb0] = (main[0x5fb0]-main[0]-sum(main)) & 255
    changed = any(chips['gyrussk.2'][a-0x2000]!=v for a,v in extra.items())
    if changed:replace_db(ROOT/'src/gyruss-nova/asm/chips/gyrussk_2.asm',extra)
    for address, value in changes.items():
        if chips[f'gyrussk.{address//0x2000+1}'][address % 0x2000] == value:
            continue
        if address==0x25b0:
            replace_db(ROOT/'src/gyruss-nova/asm/chips/gyrussk_2.asm',{address:value})
            changed=True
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
    if (sum(main[0x24c1:0x25c1])&255)!=0xe6 or main[0x25af]!=6 or main[0x1581:0x1596]!=bytes.fromhex('21c1240e003a2c9496230d20fbee1e322c94c30b08'):
        raise ValueError('Native credit/start state arithmetic or E6 sum changed')
    values = encode(json.loads(CONFIG.read_text(encoding='utf-8')))
    if main[0x3e76:0x3e81] != armor_thresholds(json.loads(CONFIG.read_text())):
        raise ValueError('Center armor thresholds differ from workbook')
    if main[0x4122:0x412d] != values or main[0x412e:0x4131] != bytes.fromhex('e4a100'):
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
    if any(main[address]!=value for address,value in REGULAR_FIRE_ALLOWANCES.items()):
        raise ValueError('Regular-wave zero-fire allowances must be replaced with4/8/8')
    if any(main[a]!=v for a,v in REGULAR_FIRE_WINDOWS.items()):
        raise ValueError('Opening and maximum-rank firing windows must stay in range')
    if any(not 1<=main[p+6]<=8 for row in pairs for p in row):
        raise ValueError('Every regular parameter record must permit enemy shots')
    if main[0x417e:0x4181] != bytes.fromhex('870087') or main[0x418e:0x4194] != bytes.fromhex('3e010034ebd7'):
        raise ValueError('Compressed native parameter row/phase selector changed')
    encoded=bytes(((address & 0xf0) | ((address >> 8)-0x90)) for address in DESTINATIONS)
    if main[0x41c4:0x41d3] != encoded:
        raise ValueError('Native parameter destination order changed')
    for address, expected in ((0x0df2,'7800e603fe03286fcdd45d210a96347efe1238023611'),
                              (0x3e2d,'cddb0d'), (0x4194,'cddb0d'), (0x5057,'cddb0d'),
                              (0x41a6,'cdb0a6'),
                              (0x0e2f,'cdd341'),
                              (0x41d3,'d511ffffcd9441d11605ffc9'),
                              (0x52e6,'3a0b9bf5dd21249bfd21089bfd360740'), (0x5315,'c30756'), (0x5607,'6f22099b'),
                              (0x26e2,'3aae91a7c27131'),
                              (0x4ecb,'3a0a9621a244d7eb'+('3a479efe02cae04e' if fast_independent() else 'c3db4e0000000000')),
                              (0x335a,'c360a6af322c9bc9'),
                              (0x4f11,'3e01c37053'),
                              (0xbe9,'c3a01e')):
        if main[address:address+len(bytes.fromhex(expected))] != bytes.fromhex(expected):
            raise ValueError(f'Progression runtime hook changed at{address:04X}')
    if main[0x44a2:0x44c6]!=b''.join((0x9c00+64*((v-0x4fd2)//16)).to_bytes(2,'little')for v in ENEMY_QUARTERS):
        raise ValueError('Native enemy-index to fixed-vector mapping changed')
    return ['Relative progression:11 exact100%-baseline profiles; immutable native-sized vectors; distance clocks scale entry/turn/wait timing; Nova-relative100/110/120/130 fire schedules; multiplied100/125/150/175 chance clock; native fixed100 vector and chance-fire veto retained']

if __name__ == '__main__':
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    generate()
