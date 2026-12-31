"""Compile bonus captions, time settings and illustrated instructions for Nova."""
from pathlib import Path
from string import ascii_uppercase

from openpyxl import load_workbook

ROOT = Path(__file__).resolve().parents[1]
WORKBOOK = ROOT / 'GyrussNova-BonusWins.xlsx'
PLANETS = ('Meptune', 'Uranus', 'Saturn', 'Yupiter', 'Mars', 'Earf')
# Caption tiles, using the initials font for missing letters.
GLYPHS = dict(zip(ascii_uppercase + " !'", bytes.fromhex(
    'ee b5 dc 01 0f 93 9d 7f 48 40 51 8b 3a 47 b1 fa c6 6d 37 39 f5 ae 2a 0d a7 0b 83 67 d9')))
WIDTH = 24


def lines(text):
    if not isinstance(text, str) or not text.strip() or not text.isascii():
        raise ValueError('expected a nonempty ASCII message')
    text = text.strip().upper()
    unknown = set(text) - GLYPHS.keys()
    if unknown:
        raise ValueError(f'unsupported characters {sorted(unknown)}')
    if len(text) <= WIDTH:
        return text, ''
    splits = [(text[:i], text[i+1:]) for i, c in enumerate(text)
              if c == ' ' and max(i, len(text)-i-1) <= WIDTH]
    if not splits:
        raise ValueError(f'message must fit two {WIDTH}-character lines at a word break')
    return min(splits, key=lambda pair: abs(len(pair[0])-len(pair[1])))


def messages(path=WORKBOOK):
    book = load_workbook(path, read_only=True)
    result = {}
    try:
        for row, (planet, trip, message) in enumerate(
                book.worksheets[0].iter_rows(max_col=3, values_only=True), 1):
            if (planet, trip, message) == (None, None, None):
                continue
            try:
                if planet not in PLANETS or type(trip) is not int or not 1 <= trip <= 3:
                    raise ValueError(f'invalid planet or loop {planet!r}, {trip!r}')
                key = (trip, planet)
                if key in result:
                    raise ValueError(f'duplicate {planet} loop {trip}')
                result[key] = lines(message)
            except ValueError as exc:
                raise ValueError(f'{path.name} row {row}: {exc}') from exc
    finally:
        book.close()
    order = [(trip, planet) for trip in range(1, 4) for planet in PLANETS]
    missing = [key for key in order if key not in result]
    if missing:
        raise ValueError(f'{path.name} missing bonus wins: {missing}')
    return [result[key] for key in order]


def record(pair):
    # The first record also erases FAILURE BONUS on partial results.
    # Keep it on row 14 even when a continuation is needed.
    out = bytearray()
    # Each row has a constant address, color and terminator. The IRQ
    # restores those eight bytes per pair when expanding into shared RAM.
    for line in pair:
        padded = line.rjust(len(line)+(WIDTH-len(line))//2).ljust(WIDTH)
        if line:
            out.extend(GLYPHS[c] for c in padded)
        else:
            out.extend([0x9e] * WIDTH)  # No second row to draw or clear.
    return bytes(out)


def dispatch():
    from capacity import Program
    p = Program(0xe800)
    # F7C0 loaded A and tested Z. JMP preserves N. Warm bootstrap remains
    # inside the IRQ, with the original context and acknowledgement protocol.
    p.branch('2b', 'banner', 'BMI high-bit banner request')
    p.emit('86', '01', 'LDA #1')
    p.emit('b7', '67f7', 'STA bootstrap context')
    p.emit('7e', 'f74a', 'JMP warm bootstrap poll')
    p.label('banner')
    p.emit('34', '54', 'PSHS B,X,U')
    # $F0 is outside the playable banner range $80..$C7. Copy the
    # noncombat report into the idle motion page and the two unused
    # sprite-bank tails, preserving both sprite lists and all queues.
    # F2 replaces only the text and page-specific code. Both sprite
    # tails keep the same scheduler and input handlers throughout.
    p.emit('81', 'f2', 'CMPA #$F2')
    p.branch('26', 'other', 'BNE other page')
    p.emit('8e', 'ec20', 'LDX #chain and ending page')
    p.emit('ce', '6600', 'LDU #shared motion page')
    p.emit('5f', note='CLRB: 256 bytes')
    p.label('second')
    p.emit('a6', '80', 'LDA ,X+')
    p.emit('a7', 'c0', 'STA ,U+')
    p.emit('5a', note='DECB')
    p.branch('26', 'second', 'BNE transfer')
    p.branch('20', 'done', 'BRA acknowledge')
    p.label('other')
    p.emit('8e', 'ed20', 'LDX #time report')
    p.emit('81', 'f0', 'CMPA #$F0')
    p.branch('25', 'heading', 'BLO heading')
    p.branch('27', 'page', 'BEQ time report')
    p.emit('8e', 'ee90', 'LDX #illustrated attract guide')
    p.label('page')
    for dest, count in ((0x6600, 256), (0x61c8, 56), (0x63c8, 56)):
        p.emit('ce', f'{dest:04x}', 'LDU #destination')
        p.emit('c6', f'{count%256:02x}', 'LDB length')
        p.label(str(dest))
        p.emit('a6', '80', 'LDA ,X+')
        p.emit('a7', 'c0', 'STA ,U+')
        p.emit('5a', note='DECB')
        p.branch('26', str(dest), 'BNE transfer')
    p.label('done')
    p.emit('35', '54', 'PULS B,X,U')
    p.emit('7f', '67f6', 'CLR request after complete report')
    p.emit('7e', 'f7cd', 'JMP ready gate')
    p.label('heading')
    p.emit('84', '7c', 'ANDA #$7C: zero-based stage rounded down to a planet')
    p.emit('81', '48', 'CMPA #72')
    p.branch('25', 'valid', 'BLO playable')
    p.emit('4f', note='CLRA: bound an invalid request to the first record')
    p.label('valid')
    p.emit('c6', '0c', 'LDB #12')
    p.emit('3d', note='MUL: 48 bytes per planet')
    p.emit('c3', 'e8c0', 'ADDD #table')
    p.emit('1f', '01', 'TFR D,X')
    p.emit('ce', '61c8', 'LDU #shared suffix after final paired view')
    for row in (14, 16):
        p.emit('cc', f'{0x60+row:02x}87', 'LDD #tile address in Z80 order')
        p.emit('ed', 'c1', 'STD ,U++')
        p.emit('86', '01', 'LDA #gold')
        p.emit('a7', 'c0', 'STA ,U+')
        p.emit('c6', '18', 'LDB #24 glyphs')
        p.label(f'line{row}')
        p.emit('a6', '80', 'LDA ,X+')
        p.emit('a7', 'c0', 'STA ,U+')
        p.emit('5a', note='DECB')
        p.branch('26', f'line{row}', 'BNE copy glyph')
        p.emit('86', '9e', 'LDA #text terminator')
        p.emit('a7', 'c0', 'STA ,U+')
    p.branch('20', 'done', 'BRA acknowledge both rows')
    return p


def time_settings():
    from tuning_workbook import WORKBOOK as tuning
    book = load_workbook(tuning, read_only=True)
    try:
        if 'Time bonus' not in book.sheetnames:
            return 75, 5  # Workbooks saved before the timer was added.
        sheet = book['Time bonus']
        target, rate = sheet['B5'].value, sheet['B6'].value
        for cell, value, low, high in (('B5', target, 1, 166), ('B6', rate, 0, 9)):
            if type(value) is not int or not low <= value <= high:
                raise ValueError(f'Time bonus {cell} must be a whole number from {low} to {high}')
        return target, rate
    finally:
        book.close()


# Each page has one A600 window. Only the first carries enemy views.
# Bank 1 pictures appear with the following bank 0 label on the same tick.
# On the rotated display, bit 7 mirrors the clock's left tiles to the right.
GUIDE_GLYPHS = GLYPHS | dict(zip("0123456789,.", bytes.fromhex(
    "6e 17 8f 73 c0 76 41 92 e0 1a 35 d3")))


def guide_rows(minutes, rate):
    first = [
        (4, 2, 6, "POINTS PER HIT"),
        (7, 10, 5, "FLYING     100"),
        (9, 10, 5, "PARKED      50"),
        (12, 10, 5, "SHIELDED ENEMIES"),
        (14, 10, 5, "TAKE 3 HITS"),
        (18, 2, 6, "FORMATION GUIDE"),
        (21, 3, 0x21, [1, 0, 4, 0, 16]),
        (21, 10, 5, "FLIGHT PATH"),
        (24, 3, 0x21, [105, 0, 0, 26]),
        (24, 10, 5, "ENTRY POINT"),
        (26, 10, 5, "AND FIRST TURN"),
    ]
    second = [
        (4, 2, 6, "CHAIN BONUS"),
        (7, 2, 1, "CLEAR WHOLE FORMATIONS"),
        (9, 2, 5, "1000, 1500, ..., 5000"),
        (11, 2, 5, "RESETS ON DEATH"),
        (18, 2, 6, "FINISH ALL 3 TRIPS BONUS"),
        (20, 2, 0x22, [0xee, 0xf2]),
        (21, 2, 0x22, [0xf3, 0xf4]),
        (21, 6, 5, "25000 PER SPARE SHIP"),
    ]
    if rate:
        unit = "POINT" if rate == 1 else "POINTS"
        second.extend([
            (24, 2, 0x22, [0x97]), (24, 3, 0xa2, [0x97]),
            (25, 2, 0x22, [0x9b]), (25, 3, 0xa2, [0x9b]),
            (24, 6, 5, f"{rate} {unit} PER .1"),
            (26, 6, 5, "SECOND FASTER THAN"),
            (28, 6, 5, f"{minutes} MIN OF PLAY"),
        ])
    else:
        second.append((26, 2, 1, "TIME BONUS OFF"))
    return first, second


def guide_data(rows):
    data = bytearray()
    for row, x, color, text in rows:
        if not (4 <= row <= 29 and 2 <= x and x + len(text) <= 26):
            raise ValueError(f"Guide line exceeds the screen: {text}")
        tiles = [GUIDE_GLYPHS[c] for c in text] if isinstance(text, str) else text
        data.append(color)
        data.extend((0x87a0 - 32*x + row).to_bytes(2, "little"))
        data.extend(tiles)
        data.append(0x9e)
    return bytes(data) + b'\x00'


def write_guide_text(folder, minutes, rate):
    for n, rows in enumerate(guide_rows(minutes, rate), start=1):
        data = guide_data(rows)
        size = 0xb0 if n == 1 else 0xf9
        if len(data) > size:
            raise ValueError(f"Guide page {n} needs {len(data) - size} more bytes")
        source = "; Generated by tools/bonus_wins.py. Color, address, tile codes, terminator.\n"
        for row in rows:
            values = ",".join(f"${v:02X}" for v in guide_data([row])[:-1])
            source += f"    DB {values} ; {row[3]}\n"
        source += "    DB 0\n"
        path = folder / ("guide-ships.asm" if n == 1 else "guide-points.asm")
        if not path.exists() or path.read_text() != source:
            path.write_text(source)


def generate():
    target = ROOT / 'src/gyruss-nova/asm/capacity/bonus-wins.asm'
    source = '; Generated by tools/bonus_wins.py. Encoded opcodes and raw text DATA.\n'
    source += dispatch().source(0xe8c0)
    for index, pair in enumerate(messages()):
        source += '    ASSERT $ == $%04X ; Board %d\n' % (0xe8c0 + 48*index, 4*index+4)
        data = record(pair)
        for i in range(0, 48, 12):
            source += '    DB ' + ','.join('$%02X' % x for x in data[i:i+12]) + '\n'
    source += '    ASSERT $ == $EC20\n'
    target_minutes, multiplier = time_settings()
    write_guide_text(target.parent, target_minutes, multiplier)
    source += '    INCLUDE "../ending/guide-bonus.asm"\n'
    limit = 60 * target_minutes
    source += (f'TIME_LIMIT EQU {limit}\nTIME_MULTIPLIER EQU {multiplier}\n'
               f'TIME_SECONDS EQU ${limit%100:02d}\nTIME_HUNDREDS EQU ${limit//100:02d}\n'
               '    INCLUDE "../ending/time.asm"\n')
    if not target.exists() or target.read_text() != source:
        target.write_text(source)


def validate(main, sub):
    for addr, data in ((0xc75, 'cd191f'), (0xd4b, '1603cd241f'),
                       (0x1f19, '3a0996f68032f6a7c3924e411e44ff1e19ff1cc9'),
                       (0x40d8, 'c8a1'), (0x412e, 'e4a1')):
        if not main.startswith(bytes.fromhex(data), addr):
            raise ValueError(f'Bonus heading hook changed at {addr:04X}')
    if not sub.startswith(bytes.fromhex('9467f6a5085ce800'), 0x17c0):
        raise ValueError('Bonus request IRQ dispatch changed')
    code = b''.join(raw for _, raw, _ in dispatch().resolved_rows())
    records = b''.join(record(pair) for pair in messages())
    if sub[0x800:0xc20] != code.ljust(192, b'\xff') + records:
        raise ValueError('Physical bonus message block differs from workbook')
    # Both attract entries must match the relocated code in the two
    # normally unused sprite tails. Keep the demo and turn table intact.
    if (not main.startswith(bytes.fromhex('7b3cdaa18f2e'), 0xf36)
            or not sub.startswith(bytes.fromhex('cdf900cdd601'), 0xf90)
            or not sub.startswith(bytes.fromhex('3a4094'), 0xfa2)
            or not sub.startswith(bytes.fromhex('2807cd0702'), 0xfc8)):
        raise ValueError('Attract guide entry or demo return changed')
    minutes, rate = time_settings()
    first, second = map(guide_data, guide_rows(minutes, rate))
    if (not sub.startswith(first, 0xee0) or not sub.startswith(second, 0xc27)
            or not sub.startswith(bytes.fromhex('cd0441'), 0xc20)
            or sub[0xc26] != 0xc9):
        raise ValueError('Attract guide differs from scoring settings')
    seconds = minutes * 60
    for addr, data in ((0x08b3, 'cdb09ecda10e'), (0x0c04, 'cd2353'),
                       (0x0ebb, '210696347efe3cd836002c34c02c34c9'),
                       (0x09a0, 'cd5c3c'), (0x3b80, 'cd5c3c'), (0x55af, 'd46a3c'),
                       (0x3c6a, 'cd4644cda3237efe21c0cd00a63e0318eb3ef1cda023c3c8a1'),
                       (0x5f7f, '22189f')):
        if not main.startswith(bytes.fromhex(data), addr):
            raise ValueError(f'Active timer hook changed at {addr:04X}')
    if (not sub.startswith(bytes.fromhex('cdbb0e'), 0x199f)
            or not sub.startswith(bytes.fromhex('210a003a0696'), 0xd20)
            or sub[0xd8e:0xd91] != b'\x11' + (-seconds).to_bytes(2, 'little', signed=True)
            or not sub.startswith(bytes.fromhex('ebaf06032ded6710fb'), 0xdbb)
            or sub[0xdc4:0xdc6] != bytes((0x06, rate + 1))
            or sub[0xe7c:0xe7f] != bytes.fromhex(f'00{seconds%100:02d}{seconds//100:02d}')):
        raise ValueError('Active time report or workbook settings changed')
    return (f'18 perfect bonus headings E800..EC1F, time report ED20..EE8F, attract guide EC20..ED1F and EE90..EFFF, '
            f'{minutes} minutes at {rate} points per tenth')
