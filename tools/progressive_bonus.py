"""Source-authored formation bonus sprites and their bounded allocation audit."""
import re
from pathlib import Path

from export_graphics import sprite
from project import ROOT

GLYPHS = (0x2b, 0x2c, 0x2d, 0x2e, 0x2f, 0x56, 0x57, 0x81, 0x95)
NEW_GLYPHS = GLYPHS[5:]
SPRITE_CHIPS = ('gyrussk.6', 'gyrussk.5', 'gyrussk.8', 'gyrussk.7')


def original_sprite_source():
    parts = []
    for chip_index, name in enumerate(SPRITE_CHIPS):
        data = bytearray(8192)
        seen = set()
        path = ROOT / 'src/originals/asm/graphics' / (name.replace('.', '_') + '.asm')
        for line in path.read_text().splitlines():
            m = re.match(r'\s*DB ((?:\$[0-9A-F]{2},?)+)\s*; \$([0-9A-F]{4})', line)
            if m:
                start = int(m[2], 16) - chip_index*8192
                for i, value in enumerate(m[1].split(',')):
                    data[start+i] = int(value[1:], 16)
                    seen.add(start+i)
        if seen != set(range(8192)):
            raise ValueError('Incomplete canonical sprite assembly: ' + str(path))
        parts.append(data)
    return b''.join(parts)


def authored_pixels(raw):
    def upright(code):
        p = sprite(raw, code & 1, code >> 1)
        return [[p[15-x][y] for x in range(16)] for y in range(8)]
    native = upright(0x2f)  # 3000, including native zeros, spacing and pens.
    five = upright(0x2c)  # Second digit from native1500.
    result = {}
    for code, digit, half in ((0x56, 3, True), (0x57, 4, False),
                              (0x81, 4, True), (0x95, 5, False)):
        p = [row[:] for row in native]
        if digit == 4:
            shape = ('..#.','.##.','#.#.','#.#.','####','..#.','..#.')
            pen = next(v for row in native for v in row if v)
            for y in range(1, 8):
                p[y][:4] = [pen if c == '#' else 0 for c in shape[y-1]]
        elif digit == 5:
            for y in range(8):
                p[y][:4] = [0] + five[y][5:8]
        if half:
            for y in range(8):
                p[y][5:8] = five[y][5:8]
        # Inverse of the native upright display rotation.
        result[code] = [[p[x][15-y] for x in range(8)] for y in range(16)]
    return result


def compiled_sprites():
    raw = original_sprite_source()
    output = bytearray(raw)
    masks = {}
    xs = (0, 1, 2, 3, 64, 65, 66, 67)
    ys = tuple(range(0, 64, 8)) + tuple(range(256, 320, 8))
    planes = (0x4000*8+4, 0x4000*8, 4, 0)
    for code, pixels in authored_pixels(raw).items():
        if any(v for row in sprite(raw, code & 1, code >> 1) for v in row):
            raise ValueError('Reserved view is not the established blank: ' + hex(code))
        for y in range(16):
            for x in range(8):
                for plane, offset in enumerate(planes):
                    bit = (code & 1)*128 + (code >> 1)*512 + xs[x] + ys[y] + offset
                    address, mask = bit//8, 1 << (7-bit%8)
                    masks[address] = masks.get(address, 0) | mask
                    output[address] = (output[address] & ~mask) | (mask if pixels[y][x] & (1 << (3-plane)) else 0)
    return bytes(output), masks


def audit_native_art(main):
    """Enumerate bounded native sprite-code generators, not blank-byte guesses.

    Primary radial/type/heading triples, alternate triples, background poses,
    death sequences, polar shapes and their second pieces are all included.
    High-code attribute bit5 is part of a view's identity.
    """
    used = set()
    word = lambda p: int.from_bytes(main[p:p+2], 'little')
    def add(code, attr):
        used.add((code, bool(attr & 32)))
    def pair(code, attr):
        add(code, attr)
        if attr & 16:
            add((code+1) & 255, attr)
    for radius in range(16):
        for heading in range(8):
            for angle in range(8):
                p = word(0x3b51+2*radius) + word(0x3b71+2*heading) + 3*angle
                for palette in range(4):
                    attr = (main[p+2]+palette) & 255
                    add(main[p], attr)
                    if attr & 16:
                        add(main[p+1], attr)
        for angle in range(8):
            p = word(0x31e1+2*radius) + 3*angle
            for palette in range(4):
                attr = (main[p+2]+palette) & 255
                add(main[p], attr)
                if attr & 16:
                    add(main[p+1], attr)
        for state in range(4):
            p = word(0x3199+2*radius) + 2*state
            pair(main[p], main[p+1])
    for start, count in ((0x2f54,32), (0x1116,16), (0x30a1,8), (0x460a,8)):
        for i in range(count):
            p = start+2*i
            pair(main[p], main[p+1])
            #2F4A can promote the second polar piece when bit4 is clear.
            if start in (0x2f54,0x1116):
                add((main[p]+1)&255,main[p+1])
    for radius in range(8):
        for angle in range(8):
            p = word(0x2fb0+2*radius)+2*angle
            pair(main[p],main[p+1]);add((main[p]+1)&255,main[p+1])
    for a, count in ((0x46f8,5),(0x4ab3,8),(0x4b48,32),(0x1ae2,6)):
        for code in main[a:a+count]:
            add(code,0)
    for i in range(32):
        p = 0x5ead+5*i
        for code in main[p+1:p+5]:
            add(code,main[p])
    for code in main[0x5fc0:0x6000]:
        add(code,0x20)  # Planet approach's enlarged ship at1C78 sets bit5.
    for code in range(0x3e,0x46):
        add(code,0x08)  #3155's radius/frame generator.
    for code in (0,0x26,0x27,0x28,0x29,0x5b,0x67):
        add(code,0)
    for code in range(0x2a,0x30):
        add(code,0x48)  # Native score/power-up popups.
    for code in range(0xf8,0x100,2):
        add(code,0xf8)  #30C4 sets both orb pieces to the SAME even high code.
    conflicts = [(code,False) for code in NEW_GLYPHS if (code,False) in used]
    if conflicts:
        raise ValueError('Native graphics overlap new score views: ' + repr(conflicts))
    return dict(enumerated_views=len(used), reserved_low_code_bytes=list(NEW_GLYPHS), conflicts=conflicts)


def validate(chips):
    expected, masks = compiled_sprites()
    actual = b''.join(chips[n] for n in SPRITE_CHIPS)
    if actual != expected:
        raise ValueError('Progressive bonus artwork or unrelated sprite data changed')
    if len(masks) != 256:
        raise ValueError('Unexpected progressive popup bit allocation')
    return ['Progressive bonus: four reserved native-sized sprite views; every unrelated sprite bit retained']


def generate():
    from title_logo import replace_source_bytes
    expected, masks = compiled_sprites()
    for i, name in enumerate(SPRITE_CHIPS):
        changes = {a: expected[a] for a in masks if i*8192 <= a < (i+1)*8192}
        if changes:
            path = ROOT/'src/gyruss-nova/asm/graphics'/(name.replace('.','_')+'.asm')
            replace_source_bytes(path,changes)


if __name__ == '__main__':
    generate()
