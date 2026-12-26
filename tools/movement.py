"""Compile the Nova route streams while preserving their shared addresses."""
import json
from pathlib import Path

FOLDER = Path(__file__).resolve().parents[1]/'src/gyruss-nova/asm/progression'
INDEX = 0x577e
BLOCKS = (('first', 0x57ef, 0x5854), ('last', 0x5870, 0x590e))


def route_tables(folder=FOLDER):
    routes = json.loads((folder/'routes.json').read_text())
    if len(routes) != 47 or INDEX + 2*len(routes) != 0x57dc:
        raise ValueError('Route index must fit before the 57DC reset')
    pointers = []
    streams = {}
    for r in routes:
        p = int(r['address'], 16)
        pointers.append(p)
        if p < 0x57ef:
            # Earlier streams are interleaved with other tables and code.
            if set(r) != {'address'}:
                raise ValueError('Shared route stream must stay in its owning module')
            continue
        if (p in streams or r['end'] not in (254, 255) or
                not 0 < len(r['steps']) < 128 or
                any(not (0 <= h < 254 and 0 < t <= 255) for h, t in r['steps'])):
            raise ValueError(f'Invalid route at {p:04X}')
        streams[p] = bytes(x for pair in r['steps'] for x in pair) + bytes([r['end']])
    return pointers, streams


def compile_routes(folder=FOLDER):
    pointers, streams = route_tables(folder)
    header = '; Generated from routes.json. Each step is a heading and native tick count.\n'
    lines = [header, '    ASSERT $ == $577E\nENEMY_ROUTE_POINTERS:\n']
    for i in range(0, len(pointers), 8):
        lines.append('    DW '+','.join(f'${p:04X}' for p in pointers[i:i+8])+'\n')
    lines.append('    ASSERT $ == $57DC\n')
    (folder/'route-index.asm').write_text(''.join(lines))
    for name, start, end in BLOCKS:
        lines = [header]
        pos = start
        while pos < end:
            if pos not in streams:
                raise ValueError(f'Gap or overlap in route storage at {pos:04X}')
            code = streams.pop(pos)
            lines.append(f'    ASSERT $ == ${pos:04X}\n')
            lines.append('    DB '+','.join(f'${x:02X}' for x in code)+'\n')
            pos += len(code)
        if pos != end:
            raise ValueError('Route crossed its storage boundary')
        lines.append(f'    ASSERT $ == ${end:04X}\n')
        (folder/f'route-{name}.asm').write_text(''.join(lines))
    if streams:
        raise ValueError('Unexpected route stream outside assigned storage')


def generate_vectors(folder=FOLDER):
    """Factor exact per-speed displacement rows into base words and ADD runs.

    One regular tick advances two base increments, a pair advances four.
    Explicit 2x/4x tables would need 1024 additional bytes. Factor each
    component independently, including directions with a negative delta.
    """
    from survival import BASES
    scoring = folder.parent/'scoring'
    banks = json.loads((scoring/'vector-quarters.json').read_text())['tables']
    if len(banks) != len(BASES):
        raise ValueError('Missing vector banks')
    lines = ['; Generated native-size movement words shared by all clock rates.',
             '    ASSERT $ == $4FD2']
    runs = {}
    for bank, source in enumerate(banks):
        quarter = source['quarter']
        if (source['original_address'] != BASES[bank] or
                source['ram_address'] != 0x9c00 + bank*64 or len(quarter) != 8 or
                not all(0 < word < 0x8000 for word in quarter)):
            raise ValueError(f'Bad movement bank {bank}')
        # The boot expander reflects these words around a zero crossing.
        half = quarter + [0] + [-v for v in reversed(quarter[1:])]
        angular = half + [-v for v in half]
        radial = angular[-8:] + angular[:-8]
        for axis, words in [('angle', angular), ('radius', radial)]:
            for ticks in (1, 2):
                target = [(x * 2 * ticks) & 0xffff for x in words]
                steps = [0]*32
                for count in range(1, 5):
                    steps = [(x + y) & 0xffff for x, y in zip(steps, words)]
                    if steps == target:
                        break
                if steps != target or runs.setdefault((axis, ticks), count) != count:
                    raise ValueError('Cannot share a fixed-point update across banks')
        lines.append('    DW '+','.join(f'${v:04X}' for v in quarter))
    lines.append('    ASSERT $ == $5052')
    (scoring/'vector-quarters.asm').write_text('\n'.join(lines)+'\n')
    for axis, reg in [('angle','DE'), ('radius','BC')]:
        one = runs[axis, 1]
        extra = runs[axis, 2] - one
        op = f'    ADD HL,{reg}\n'
        label = axis.upper()+'_SINGLE'
        (folder/f'{axis}-increments.asm').write_text(
            '; Generated one/two-tick displacement. ADD HL preserves Z.\n'
            f'    JR Z,{label}\n'+op*extra+label+':\n'+op*one)


def validate_movement(main, native, formation=False):
    """Protect pointer sharing, the three code joins and diagnostic paths."""
    from progression import fast_chance
    pointers, streams = route_tables()
    original = (FOLDER.parents[2]/'originals/build/cpu-main.bin').read_bytes()
    if main[0x6d] != 0x80 or main[INDEX:0x57dc] != b''.join(p.to_bytes(2,'little') for p in pointers):
        raise ValueError('Reflection or route pointer table changed')
    for i,p in enumerate(pointers):
        if i == 11:
            if p != 0x5110 or main[p:p+7] != original[0x398b:0x3992]:
                raise ValueError('Relocated route 11 changed')
            continue
        if p in streams:
            data = streams[p]
        else:
            pos = p
            while pos < p+256 and original[pos] < 254:
                pos += 2
            if pos >= p+256:
                raise ValueError(f'Unterminated route at {p:04X}')
            data = original[p:pos+1]
        if main[p:p+len(data)] != data:
            raise ValueError(f'Compiled route differs at {p:04X}')
    guards = {
        0x26ef: 'dd7e054f87c67e6f26577e2c666fdd7e0687cffefe3016cb792804473e8090'
                'dd7701237edd7707dd3406c90000280e3aae91a73e0228023e04dd770ac9dd360a05dd360bc0c9',
        0x4f37: 'cddb4ec3f64e',
        0x3c41: 'c5cd2419f1c36d46',
        0x4998: '3df5cd114ff1a7c8c3663100' if fast_chance() else 'c5cd114ff1a7c4f64ec37131',
    }
    if native:
        guards.update({0x26ef: original[0x26ef:0x2735].hex(), 0x3c41: '00'*8, 0x4998: '00'*12})
    else:
        # These routines used to be duplicated inline. The jumps enter
        # identical tails, including the branch out of 11B6 to 11F6.
        for a, b, length in ((0x119f,0x11df,23), (0x191f,0x44f4,33), (0x466b,0x468b,24)):
            expected = bytearray(original[a:a+length])
            if a == 0x466b:
                # Nova already stores each orb's angle in IX+6.
                expected[5:8] = bytes.fromhex('dd7e06')
            if main[b:b+length] != expected:
                raise ValueError(f'Movement helper displaced a nonduplicate at {a:04X}')
        guards.update({
            0x11f6: '3a4094',
            0x4515: 'c9',
            0x119f: '183edd6e03fd6600280209090909fd7400dd7503c900000000',
            0x191f: 'cdf444181c'+original[0x4edb:0x4ef6].hex()+'c9',
            0x466b: '181ea7dd6e02fd6603280219191919fd7403dd7502c3a111c3a346',
        })
    for addr, code in guards.items():
        if main[addr:addr+len(code)//2] != bytes.fromhex(code):
            raise ValueError(f'Compiled movement code changed at {addr:04X}')
    return ['47 bounded formation routes, packed regular angle/radius updates and native diagnostic vector entry']
