"""Pure metadata/graphics interface for hardware entrance previews.

No ROM reads, allocation, random state or emulator calls. Coordinates are in
the upright224x256 playfield; the returned address uses the board's ROT90 map.
"""

WARNING_FRAMES = 60 # Appearance-to-publication delay; never a forced preview hold.
STATE_START, STATE_END = 0x9b00, 0x9b30
FAMILIES = ('cross','fan','column','sweep','zigzag','pincer')


ROTATION_BINS = tuple(range(0, 256, 16))


def selected_arrow_offset(formation, *, formation_speed_percent=100, bonus_speed_percent=100):
    """Bearing calibration follows the movement preset, not the wave reflection."""
    speed = 100 # Native-sized geometric ticks, independent of traversal clock.
    return formation.get('arrow_offset_by_speed', {}).get(str(speed), formation['arrow_offset'])


def bonus_icon_index(formation):
    """Two routes per planet. Batches 3 and 4 repeat 1 and 2 transformed."""
    # Keep Mars/Earth in slots 0..7. Their layout bit 2 belongs to the
    # safe-start lookup until 046B clears it, so they cannot use slots 8..11.
    # Put the first two planets last, leaving Saturn through Earth at 0..7.
    planet, batch = divmod(formation['id'] - 24, 4)
    return ((planet - 2) % 6) * 2 + (batch & 1)


def profile(formation, **speeds):
    """High five bits are the bearing. Low three select a tile within a bank."""
    if formation['chance']:
        index = bonus_icon_index(formation)
        slot = index - 4 if index >= 8 else index
    else:
        slot = FAMILIES.index(formation['icon_family'])
    return (selected_arrow_offset(formation, **speeds) & 0xf8) | slot


# Each half-turn has four equally likely starts. The rows overlap so that
# the three patterns fit in eight bytes. Opposite starts use random bit 7.
BONUS_STARTS = (0, 3, 4, 5, 2, 1, 7, 0)
BONUS_ROWS = (0, 4, 0, 4, 4, 1, 4, 1)  # catalog 40..47, independent of board


def rotation_for_sample(pattern, sample):
    if pattern < 40:
        return sample & 0xf0
    offset = BONUS_ROWS[pattern - 40]
    return (sample & 128) | (BONUS_STARTS[offset + ((sample >> 1) & 3)] << 4)


def write_entrance_tables(asm, catalog):
    # The selector holds the random byte rotated right once.
    def data(values):
        return '    DB ' + ','.join(f'${x:02X}' for x in values) + '\n'
    tables = {
        'bonus-starts.asm': '; Generated safe half-turn rows at offsets 0, 1 and 4.\n'
                            + data(x << 3 for x in BONUS_STARTS),
        'flags.asm': '; Generated layouts, CCW policy and bonus row offsets.\n'
                     + ''.join(data(flags(f) for f in catalog[i:i+16]) for i in range(0, 48, 16))
                     + '    ASSERT $ == $577E\n',
    }
    for name, content in tables.items():
        path = asm / 'warnings' / name
        if not path.exists() or path.read_text() != content:
            path.write_text(content)


def flags(formation):
    policy = 0
    if formation['id'] >= 40:
        if not (formation['chance'] and formation['paired'] and not formation['inner']
                and formation['storage_rotation'] in (0, 128) and not formation['storage_reverse']
                and not formation['icon_variant']):
            raise ValueError('Bonus row offset requires a paired outer layout')
        policy = BONUS_ROWS[formation['id'] - 40]
    elif formation['chance']:
        policy = 4 if bonus_icon_index(formation) >= 8 else 0
    else:
        policy = int(direction_reversal(formation, 'counterclockwise', flip='x')) << 4
    return (policy | int(formation['inner']) | (int(formation['paired']) << 1)
            | (formation.get('icon_variant', 0) << 2)
            | (int(formation.get('storage_reverse', False)) << 3)
            | formation.get('storage_rotation', 0))


DIRECTIONS = ('clockwise', 'counterclockwise', 'random')


def direction_reversal(formation, direction, *, flip='none', random_reverse=False):
    """Select a whole-formation reflection from its first stream's outgoing sweep.

    Use the retained initial-entrance sweep reference, including inner paths which
    turn before emerging. Moving a warning farther along a path must not change
    this formation direction policy. Paired streams retain their choreography.
    Rotation of the entrance does not change this handedness.
    """
    from formation_model import FLIPS
    if direction not in DIRECTIONS or flip not in FLIPS or type(random_reverse) is not bool:
        raise ValueError('Expected clockwise/counterclockwise/random, a valid flip and a boolean sample')
    if direction == 'random':
        return random_reverse
    x, y = FLIPS[flip]
    clockwise = formation.get('direction_reference_clockwise', formation['arrow_offset'] > 0) != bool(formation['records'][0][1] & 128)
    clockwise ^= x != y
    return clockwise != (direction == 'clockwise')


def arrows():
    """Sixteen bearings for clockwise and counterclockwise open sweep arrows.

    A long open stem and a two-sided arrowhead replace the closed orbit symbol.
    Bearing0 points right; the upright screen's positive angle is clockwise.
    """
    import math
    result=[]
    for bend in (1,-1):
        for direction in range(16):
            pixels=[[0]*8 for _ in range(8)]
            theta=direction*math.pi/8
            def rotate(p):
                x,y=p
                return round(3.5+x*math.cos(theta)-y*math.sin(theta)),round(3.5+x*math.sin(theta)+y*math.cos(theta))
            def line(a,b):
                x,y=rotate(a);xx,yy=rotate(b)
                n=max(abs(xx-x),abs(yy-y),1)
                for i in range(n+1):
                    u,v=round(x+(xx-x)*i/n),round(y+(yy-y)*i/n)
                    if 0<=u<8 and 0<=v<8:pixels[v][u]=3
            tip=(2.5,-0.5*bend)
            if bend:
                tail=(-2.5,2.5*bend);control=(-2.5,-0.5*bend)
                previous=tail
                for i in range(1,17):
                    t=i/16
                    p=tuple((1-t)**2*tail[k]+2*t*(1-t)*control[k]+t*t*tip[k]for k in (0,1))
                    line(previous,p);previous=p
            else:line((-2.5,0),tip)
            for y in (-2,2):line((tip[0]-2,tip[1]+y),tip)
            result.append(pixels)
    return result


def arrow_index(formation, angle, route, **speeds):
    """Use the formation's measured first16-frame path, transformed like actors."""
    offset=selected_arrow_offset(formation, **speeds)*(-1 if route&128 else 1)
    offset=min(offset,127)  # Saturate the reflected half-turn in signed storage.
    return ((angle+offset+8)&255)//16+(16 if offset<0 else 0)


def encode_glyph(pixels):
    if len(pixels) != 8 or any(len(row) != 8 or any(v not in (0, 1, 2, 3) for v in row) for row in pixels):
        raise ValueError('Expected an8x8 two-bit glyph')
    result = bytearray(16)
    for y in range(8):
        for x in range(8):
            pen = pixels[x][7-y]
            for plane, offset in ((1, 4), (0, 0)):
                if pen & (1 << plane):
                    bit = y * 8 + (x if x < 4 else x + 60) + offset
                    result[bit//8] |= 1 << (7-bit%8)
    return bytes(result)


def preview(formation, *, main, sub, flip='none', rotation=0, reverse=False, side=0, arrow_codes=None, direction=None, bonus_speed_percent=0):
    """Return the glyph, arrow and native tile address for each entry stream."""
    from formation_model import transform
    from entry_geometry import first_entry
    if direction is not None:
        reverse = direction_reversal(formation, direction, flip=flip, random_reverse=reverse)
    records = transform(formation['records'], flip, rotation=rotation, reverse=reverse)
    indices = (0, (len(records)+1)//2) if formation['paired'] else (0,)
    result = []
    for index in indices:
        angle, route, _ = records[index]
        angle = (angle + side * 128) & 255
        clockwise = (formation['arrow_offset'] > 0) != bool(route & 128)
        entry = first_entry(main, sub, formation, angle, route, bonus_speed_percent=bonus_speed_percent)
        address = entry['address']
        arrow = arrow_index(formation, entry['angle'],route,bonus_speed_percent={0:100,50:150}.get(bonus_speed_percent,bonus_speed_percent))
        result.append(dict(angle=angle, clockwise=clockwise,
                           glyph=formation['glyph_code'], arrow=arrow_codes[arrow] if arrow_codes else arrow,
                           address=address, arrow_address=entry["arrow_address"], entry=entry))
    if len(result)==2 and (result[1]['entry']['packed']-result[0]['entry']['packed']+32)&0x3f9f==0:
        result[1]['address']^=1
        result[1]['arrow_address']^=1
        for item in result:item['shared_badge']=True
    return result
