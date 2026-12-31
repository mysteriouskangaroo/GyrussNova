"""Source-defined 13-mover/10-shot experiment, physical Konami opcode encoding."""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ASM = ROOT / 'src/gyruss-nova/asm/capacity'
SUB_SUM = 0xfee8  # Native source-built physical diagnostic sum, F016..F029.
# Existing fill after terminal helper branches/returns, outside bootstrap pages.
# F7FF follows the six-entry source-pointer table after the selector's RTS.
# Together with FF54..FFEF these 101 bytes give 257*255 == 65535: every
# possible 16-bit correction fits without editing instructions or tuning DATA.
EXTRA_CHECKSUM_SPANS = (
    (0xf779, 0xf790), (0xf7aa, 0xf7c0), (0xf7ff, 0xf800),
    (0xfaaa, 0xfab0), (0xfab7, 0xfac0), (0xfad4, 0xfae0),
    (0xfafb, 0xfb10), (0xfb2d, 0xfb34),
)
EXTRA_CHECKSUM_ADDRESSES = tuple(a for lo, hi in EXTRA_CHECKSUM_SPANS for a in range(lo, hi))
CHECKSUM_RANGES = ((0xff54, 0xfff0),) + EXTRA_CHECKSUM_SPANS
assert len(EXTRA_CHECKSUM_ADDRESSES) == 101

def addresses():
    source=(ASM/'addresses.asm').read_text()+(ASM.parent/'encounter/addresses.asm').read_text()
    return {name:int(value,16)for name,value in re.findall(r'^((?:CAP|PROG|TUNE)_\w+) EQU \$([0-9A-F]+)',source,re.M)}


def opcode(value, address):
    return value ^ {0: 0x22, 2: 0x82, 8: 0x28, 10: 0x88}[address & 10]


class Program:
    """Small typed opcode/operand encoder; never encrypts data or operands.

    Only declares the explicit instructions below. Native converter input is
    a checked-in instruction declaration, not bytes read from a supplied ROM.
    """
    def __init__(self, address):
        self.start = self.pc = address
        self.rows = []
        self.labels = {}
        self.fixups = []

    def label(self, name):
        assert name not in self.labels
        self.labels[name] = self.pc

    def emit(self, op, operands='', note=''):
        op, args = bytes.fromhex(op), bytes.fromhex(operands)
        raw = bytes(opcode(v, self.pc + i) for i, v in enumerate(op)) + args
        self.rows.append([self.pc, raw, note])
        self.pc += len(raw)

    def branch(self, op, label, note):
        self.fixups.append((len(self.rows), label))
        self.emit(op, '00', note)

    def resolved_rows(self):
        rows = [[a, raw, note] for a, raw, note in self.rows]
        for index, label in self.fixups:
            address, raw, note = rows[index]
            delta = self.labels[label] - address - len(raw)
            assert -128 <= delta <= 127
            rows[index][1] = raw[:-1] + bytes([delta & 255])
        return rows

    def source(self, end, checksum_padding=False):
        rows = self.resolved_rows()
        assert self.pc <= end, (hex(self.pc), hex(end))
        text = ''.join('    DB ' + ','.join(f'${v:02X}' for v in raw) +
                       f' ; ${a:04X} {note}\n' for a, raw, note in rows)
        if checksum_padding:
            cursor = self.pc
            for lo, hi in EXTRA_CHECKSUM_SPANS:
                if self.start <= lo < end:
                    if not cursor <= lo < hi <= end:
                        raise ValueError(f'Checksum padding overlaps helper code at {lo:04X}')
                    text += f'    ASSERT $ <= ${lo:04X}\n    DEFS ${lo:04X}-$,$FF\n'
                    text += f'    ASSERT $ == ${lo:04X} ; Non-executed checksum padding.\n'
                    for start in range(lo, hi, 16):
                        text += '    DB ' + ','.join(f'NOVA_CHECKSUM_{a:04X}' for a in range(start, min(start+16, hi))) + '\n'
                    text += f'    ASSERT $ == ${hi:04X}\n'
                    cursor = hi
        return text + f'    DEFS ${end:04X}-$,$FF\n    ASSERT $ == ${end:04X}\n'


def generate():
    from progression import slot_limits
    movers,bullets=slot_limits()
    from progression import compiled_actor_target, movement_rates, movement_policy, fast_independent, fast_chance
    folder=ASM.parent/'progression'
    (folder/'rates.asm').write_text(
        '; Generated sixteenths per frame, indexed by Entry then Bonus.\n'
        '    DB '+','.join(f'${v:02X}' for v in movement_rates())+'\n')
    mode=movement_policy()
    independent=fast_independent()
    chance=fast_chance()
    variant='attack' if independent else 'native'
    for part in ('curve','sweep','approach','orbit','depart','autonomous','dispatch'):
        (folder/f'{part}-policy.asm').write_text(
            f'    INCLUDE "../progression/{variant}-{part}.asm"\n')
    # Single dispatch leaves 3CA9 available for shot math at every speed.
    native=mode=='native'
    shots=ASM.parent/'encounter'
    bits='    ADD HL,HL\n    JR NC,$+3\n    ADD HL,DE\n'
    (shots/'product-bits.asm').write_text(
        '; Generated low six bits of A * E. BC untouched, DE restored.\n'+bits*6)
    (shots/'multiply-policy.asm').write_text(
        '; Generated unsigned 8-bit product.\n'
        '    ; Seed the high bit without a branch. Carry masks E into L.\n'
        '    PUSH DE\n    ADD A,A\n    LD H,A\n    SBC A,A\n    AND E\n    LD L,A\n    LD D,0\n'+bits+
        '    JP SHOT_PRODUCT_TAIL\n    DEFS $2C93-$,0\n')
    (shots/'shot-targets.asm').write_text(
        '; Generated shot dispatch for this movement configuration.\n'
        'SHOT_AIM EQU $3CC3\nSHOT_SPEED EQU $3CD6\n')
    (shots/'cone-policy.asm').write_text(
        '; Reject unreachable targets before sampling.\n'
        '    JP SHOT_CHECK_REACH\n    NOP\n    LD A,C\n')
    (shots/'launch-policy.asm').write_text('    INCLUDE "../encounter/fast-launch.asm"\n')
    from progression import fire_min_rates
    (folder/'fire-rates.asm').write_text(
        '; Generated minimum fire profile per 16-frame block. $40 disables the extra phase.\n'
        '    DB '+','.join(f'${v:02X}' for v in fire_min_rates())+'\n')
    from movement import compile_routes, generate_vectors
    compile_routes(folder)
    generate_vectors(folder)
    for component in ('angle','radius','delta','return','schedule'):
        use_native=native or component in ('return','schedule')
        variant='native' if use_native else 'scaled'
        (folder/f'{component}-policy.asm').write_text(
            f'    INCLUDE "../progression/{variant}-{component}.asm"\n')
    # Native movement has no fractional clock or paired steps.
    # Only a workbook with accelerated clocks needs pair entry points.
    for region, baseline in [('route', 'INCLUDE "../progression/native-route.asm"'),
                             ('pair-count',''), ('pair-delta','DEFS 8,0'),
                             ('pair-chance','DEFS 12,0')]:
        target = 'read-route' if region == 'route' else 'scaled-'+region
        if mode=='formation' and region=='pair-chance':
            target='triple-chance' if chance else 'flight-chance'
        directive = baseline if native else f'INCLUDE "../progression/{target}.asm"'
        (folder/f'{region}-policy.asm').write_text(
            '; Generated from workbook movement clocks.\n'+('    '+directive+'\n' if directive else ''))
    policy='native-vector' if native else 'flight'
    count='native-count' if native else 'flight-count'
    landing='flight-wait' if mode=='formation' else 'return-pair'
    if chance:
        policy='triple-flight'
        landing='triple-wait'
    (folder/'exit-policy.asm').write_text(
        '    CALL $A653\n' if chance else '    CALL $4F16\n')
    (folder/'finish-policy.asm').write_text(
        '    INCLUDE "../progression/triple-finish.asm"\n' if chance else
        '    CALL $4EF6\n    CALL $26E2\n    JP SPEED_RESTORE\n')
    (folder/'landing-policy.asm').write_text(f'    INCLUDE "../progression/{landing}.asm"\n')
    (folder/'commit-policy.asm').write_text(
        '; Generated live actor continuation.\n'
        f'    INCLUDE "../progression/{count}.asm"\n')
    (folder/'straight-policy.asm').write_text(
        '; Generated regular or accelerated actor continuation.\n'
        '    INCLUDE "../progression/native-actor.asm"\n')
    (ASM.parent/'progression/actor-policy.asm').write_text(
        '; Generated from all eleven movement profiles.\n'
        f'    INCLUDE "../progression/{policy}.asm"\n')
    # The quarter-step experiment lost the full-frame comparison.
    # Keep the shared clock in both accelerated modes.
    for component in ('frame-clock','tick'):
        clock='attack' if independent and component=='frame-clock' else 'general'
        if chance and component=='tick':clock='triple'
        restore='' if chance or component!='tick' else (
            '    DEFS SPEED_RESTORE-$,0\n    LD A,(SPEED_REAL)\n    LD ($9400),A\n    RET\n')
        (folder/f'{component}-policy.asm').write_text(
            f'    INCLUDE "../progression/{clock}-{component}.asm"\n'+restore)
    # The same real video frame drives both poses and firing. Only the
    # distance clock depends on the movement percentages.
    frame='LD A,($9400)\n    LD (SPEED_REAL),A' if native else 'CALL SPEED_FRAME\n    DEFS 3,0'
    for name,code in (('frame',frame),('fire','LD A,(SPEED_REAL)')):
        (folder/f'{name}-policy.asm').write_text(
            '; Generated from all eleven movement profiles.\n    '+code+'\n')
    for name,op in (('call','CALL'),('tail','JP')):
        (folder/f'fire-{name}-policy.asm').write_text(
            '; Generated from workbook movement clocks.\n'
            f'    LD A,(SPEED_REAL)\n    {op} $0BC8\n')
    # A zero private count must never enter a DJNZ loop. Tail-call the
    # native scan instead, leaving the dedicated asteroid wait untouched.
    (ASM/'slots.asm').write_text(
        '; Generated from capacity/slots.json. The asteroid retains its own slot.\n'
        f'CAP_ACTOR_UPDATE EQU ${compiled_actor_target():04X} ; Whole workbook movement policy\n'
        f'CAP_SECONDARY_ACTOR EQU ${0x0bec if mode == "formation" else 0xa6bb:04X}\n'
        f'CAP_DOUBLE_VECTOR EQU ${0xa6c8 if native else 0x3c41:04X}\n'
        f'CAP_PRIVATE_COUNT EQU ${movers-10:02X}\n'
        f'CAP_BULLET_COUNT EQU ${bullets:02X}\n'
        f'CAP_RANGE_CALL EQU ${0xcd if movers>10 else 0xc3:02X} ; CALL or JP native scan\n')

    p = Program(0xf747)
    p.emit('7f', '67f7', 'CLR cold/IRQ bootstrap context; IRQ still disabled')
    p.label('poll')
    p.emit('b6', '67f6', 'LDA bootstrap request')
    p.branch('26', 'requested', 'BNE requested page')
    p.emit('b6', '67f0', 'LDA native diagnostic request')
    p.emit('81', '01', 'CMPA1')
    p.branch('27', 'cold_done', 'BEQ retain standalone native diagnostic boot')
    p.branch('20', 'poll', 'BRA await bootstrap request with IRQ masked')
    p.label('requested')
    p.emit('bd','f7d5','JSR bounded source/target/count selector for six boot pages')
    p.label('copy')
    p.label('copy_loop')
    p.emit('a6', '80', 'LDA ,X+')
    p.emit('a7', 'c0', 'STA ,U+')
    p.emit('5a', note='DECB')
    p.branch('26', 'copy_loop', 'BNE copy loop')
    p.emit('b6', '67f6', 'LDA completed request number')
    p.emit('7f', '67f6', 'CLR request: acknowledge only after the complete copy')
    p.emit('81', '03', 'CMPA3: final resident page acknowledged after pages1,2,4')
    p.branch('26', 'poll', 'BNE await next page')
    p.emit('b6', '67f7', 'LDA bootstrap call context')
    p.branch('26', 'irq_done', 'BNE continue existing IRQ after warm main reset')
    p.label('cold_done')
    p.emit('86', '01', 'LDA1: replay native IRQ enable after all three pages')
    p.emit('b7', '2000', 'STA native IRQ mask')
    p.emit('7e', 'f0b6', 'JMP unchanged foreground idle loop, not RTI')
    p.labels['irq_done']=0xf7c0 # Direct short branch preserves warm IRQ context.
    head = p.source(0xf790, checksum_padding=True)
    p = Program(0xf790)
    # FAC0 passes the explicit0180 input. Native auxiliary converters finish
    # with U0158, even though their mirrored outputs extend through0177.
    # The previous0158+8 pass incorrectly started at0160; never infer input
    # position from the furthest mirrored output address.
    p.emit('b6', '67fd', 'LDA native death/shot suppression flag')
    p.branch('26', 'skip_bullets', 'BNE skip frozen bullets during death')
    p.emit('86', f'{bullets:02x}', f'LDA{bullets} enemy bullets')
    p.emit('97', '0c', 'STA native conversion count')
    p.emit('bd', 'f386', 'JSR native four-byte polar converter')
    if bullets>=9:
        p.branch('20', 'extra', 'BRA extra movers')
        p.label('skip_bullets')
        p.emit('33', f'c8{4*bullets:02x}', f'LEAU{4*bullets},U')
        p.label('extra')
        p.emit('33', f'{0x40+48-4*bullets:02x}', 'LEAU gap,U: skip retired bullet views to01B0')
    else:
        # A gap >=16 needs a longer LEAU. Both paths end on the same
        # page (61xx/63xx), so set only U low, keeping both banks valid.
        p.label('skip_bullets')
        p.emit('1f','30','TFR U,D')
        p.emit('c6','b0','LDB #B0')
        p.emit('1f','03','TFR D,U: selected bank +01B0')
        p.emit('12',note='NOP: retain F7AA checksum boundary')
    p.emit('86', '03', 'LDA3 extra movers')
    p.emit('97', '0c', 'STA native conversion count')
    p.emit('7e', 'fa00', 'JMP relocated paired converter')
    head += p.source(0xf7c0, checksum_padding=True)
    p = Program(0xf7c0)
    p.label('irq_poll')
    p.emit('b6', '67f6', 'LDA bootstrap request during ordinary IRQ wait')
    p.labels['native_ready'] = 0xf7cd
    p.branch('27', 'native_ready', 'BEQ native ready gate')
    # Keep the zero-request branch, native gate and raster timing unchanged.
    p.emit('7e', 'e800', 'JMP dispatch nonzero request: warm bootstrap or bonus banner')
    head += p.source(0xf7cd)
    p = Program(0xf7cd)
    p.labels['irq_poll'] = 0xf7c0
    p.label('native_ready')
    p.emit('b6', '6701', 'LDA original main-ready flag')
    p.branch('27', 'irq_poll', 'BEQ poll')
    p.emit('7e', 'fbdd', 'JMP decode launch request before loading the display list')
    head += p.source(0xf7d5, checksum_padding=True)
    p=Program(0xf7d5)
    p.emit('4a',note='DECA: request1..6')
    p.emit('48',note='ASLA: word offset')
    table_load=len(p.rows);p.emit('8e','0000','LDX raw source pointer table')
    p.emit('ae','86','LDX A,X')
    p.emit('ce','6600','LDU standard staging page')
    p.emit('5f',note='CLRB:256 bytes')
    p.emit('8c','fd84','CMPX shared tuning source')
    p.branch('26','private_page','BNE standard/private source')
    p.emit('ce','6720','LDU tuning code above native handshakes')
    p.emit('c6','d0','LDB208: stop before native67F0 flags')
    p.emit('39',note='RTS')
    p.label('private_page')
    p.emit('8c','fe54','CMPX private tuning source')
    p.branch('26','page_done','BNE full page')
    p.emit('c6','00','LDB0:256 bytes private work-RAM code')
    p.label('page_done')
    p.emit('39',note='RTS')
    table=p.pc
    a,raw,note=p.rows[table_load];p.rows[table_load]=[a,raw[:1]+table.to_bytes(2,'big'),note]
    raw=bytes.fromhex('f800f900fc00fd00fd84fe54')
    p.rows.append([p.pc,raw,'Raw source addresses, never encrypted']);p.pc+=len(raw)
    head += p.source(0xf800, checksum_padding=True)
    (ASM / 'konami-head.asm').write_text('; Generated typed opcode declarations; operands remain raw.\n' + head)
    p = Program(0xfa00)
    template = json.loads((ASM / 'paired-converter.json').read_text())
    for row in template['instructions']:
        address = row['address']
        assert p.pc == 0xfa00 + address - 0xf2dc
        if address == 0xf2dc:
            p.emit('bd', 'fb70', 'JSR bounded score-popup projection; ordinary geometry unchanged')
        elif address in (0xf354, 0xf380):
            p.emit('bd', 'fab0', 'JSR high-page queue index/store')
            p.emit('12', note='NOP: preserve all native branch displacements')
        else:
            p.emit(row['opcodes'], row['operands'], row['instruction'])
    tail = p.source(0xfab0, checksum_padding=True)
    p = Program(0xfab0)
    p.emit('cb', '40', 'ADDB40h: outputs are in shared bank page1')
    p.emit('e7', '9f4211', 'STB [4211]: native queue store')
    p.emit('39', note='RTS')
    tail += p.source(0xfac0, checksum_padding=True)
    p = Program(0xfac0)
    p.emit('de', '0f', 'LDU native0118 post-player-shot cursor')
    p.emit('34', '40', 'PSHS U: retain original auxiliary input cursor')
    p.emit('33', 'c868', 'LEAU68h,U: explicit0180 added-output base')
    p.emit('bd', 'f790', 'JSR all10 bullets/all3 movers BEFORE optional stars')
    p.emit('35', '40', 'PULS U')
    p.emit('df', '0f', 'STU original0118 cursor')
    p.emit('33', 'c820', 'LEAU20h,U: native auxiliary0138 input')
    p.emit('7e', 'f63b', 'JMP native first four auxiliary positions')
    tail += p.source(0xfae0, checksum_padding=True)
    for origin, code_offset, attr_offset, dropped_pc, end in (
            (0xfae0, '41', '42', 'f463', 0xfb10),
            (0xfb10, 'c821', 'c822', 'f482', 0xfb50)):
        p = Program(origin)
        p.emit('a6', code_offset, 'LDA native auxiliary piece code')
        p.emit('81', '26', 'CMPA native one-pixel star')
        p.branch('26', 'admit', 'BNE retain unrelated auxiliary artwork')
        p.emit('a6', attr_offset, 'LDA auxiliary attributes')
        p.emit('85', '20', 'BITA high sprite-bank bit')
        p.branch('26', 'admit', 'BNE retain bank1 artwork')
        p.emit('bd', 'fb50', 'JSR native regional room check')
        p.branch('24', 'drop', 'BCC full: optional star yields to gameplay')
        p.label('admit')
        p.emit('6c', '9f4211', 'INC [4211]: original prefix append')
        p.emit('39', note='RTS to unchanged original queue store')
        p.label('drop')
        p.emit('32', '62', 'LEAS2,S: discard only this helper return')
        p.emit('7e', dropped_pc, 'JMP next optional piece / native loop advance')
        tail += p.source(min(end,0xfb34), checksum_padding=True)
    # F386 appends to an already capped list. Reapply the physical limits
    # before display so a full bucket defers the new piece, never an old one.
    p = Program(0xfb34)
    p.emit('96','11','LDA display queue page')
    p.emit('5f',note='CLRB')
    p.emit('1f','01','TFR D,X')
    for i in range(4):
        if i!=2:
            p.emit('86','17' if i in (0,3) else '29','LDA native regional cap')
        p.emit('bd','fb62','JSR clamp one bucket and advance X')
    p.emit('7e','f0cf','JMP original display selection')
    tail += p.source(0xfb50)
    p = Program(0xfb50)
    p.emit('a6', '9f4211', 'LDA selected regional queue prefix count')
    p.emit('d6', '12', 'LDB prefix offset00/40/80/C0')
    p.emit('cb', '40', 'ADDB40h')
    p.emit('c5', '80', 'BITB80h: middle regions')
    p.branch('27', 'outer', 'BEQ outer region')
    p.emit('81', '29', 'CMPA41: carry means room')
    p.emit('39', note='RTS')
    p.label('outer')
    p.emit('81', '17', 'CMPA23: carry means room')
    p.emit('39', note='RTS')
    tail += p.source(0xfb62)
    p = Program(0xfb62)
    p.emit('a1','84','CMPA ,X')
    p.branch('24','next','BCC within cap')
    p.emit('a7','84','STA ,X')
    p.label('next')
    p.emit('30','8840','LEAX 64,X')
    p.emit('39',note='RTS')
    tail += p.source(0xfb70)
    # Owned tail padding, not diagnostic compensation or another physical ROM.
    # Both paired converters share instruction offsets. The popup-only helper
    # advances its saved return by55h to the existing queue tail after projection.
    p = Program(0xfb70)
    p.emit('a6','42','LDA popup attributes')
    p.emit('80','48','SUBA48h')
    p.emit('84','bf','ANDA BFh: exact native48/88 popup attributes')
    p.branch('26','native','BNE preserve ordinary converter')
    p.emit('a6','41','LDA sprite code')
    p.emit('81','2a','CMPA first native score glyph')
    p.branch('25','native','BLO unrelated artwork')
    p.emit('81','30','CMPA end native score glyphs')
    p.branch('25','popup','BLO native500..3000 popup')
    for code in ('56','57','81'):
        p.emit('81',code,'CMPA added progressive score glyph')
        p.branch('27','popup','BEQ score popup')
    p.emit('81','95','CMPA5000 glyph')
    p.branch('26','native','BNE unrelated artwork')
    p.label('popup')
    p.emit('e6','c4','LDB radius parameter')
    p.branch('27','native','BEQ retain hidden/expired output')
    p.emit('8e','e000','LDX native radial table')
    p.emit('4f',note='CLRA')
    p.emit('a6','8b','LDA D,X: actual radius')
    p.emit('97','08','STA existing native radial scratch')
    p.emit('8e','e600','LDX native sine table')
    p.emit('e6','43','LDB angle')
    p.emit('4f',note='CLRA')
    p.emit('58',note='LSLB')
    p.emit('49',note='ROLA')
    p.emit('30','8b','LEAX D,X')
    axis_call=len(p.rows);p.emit('bd','0000','JSR signed component clamped to[-100,+100]')
    p.emit('8b','7c','ADDA124: raw coordinate24..224')
    p.emit('a7','c4','STA ,U')
    p.emit('8b','08','ADDA8: native unused second half')
    p.emit('a7','44','STA4,U')
    p.emit('30','89fe00','LEAX-512,X: cosine table')
    axis_call2=len(p.rows);p.emit('bd','0000','JSR bounded signed component')
    p.emit('8b','78','ADDA120: raw coordinate20..220')
    p.emit('a7','43','STA3,U')
    p.emit('a7','47','STA7,U')
    p.emit('ae','e4','LDX ,S: originating converter continuation')
    p.emit('30','8855','LEAX55h,X: F334 or FA58 queue tail')
    p.emit('af','e4','STX ,S: skip native projection/drop gates for popup only')
    p.emit('39',note='RTS into unchanged native/added queue tail')
    p.label('native')
    p.emit('8e','e000','LDX E000: replay displaced native instruction')
    p.emit('39',note='RTS into unchanged ordinary geometry')
    axis=p.pc
    p.emit('e6','01','LDB1,X: native magnitude')
    p.emit('96','08','LDA radius')
    p.emit('3d',note='MUL: high byte is unsigned magnitude, before any wrap')
    p.emit('81','64','CMPA100 pixels')
    p.branch('23','magnitude','BLS within safe rectangle')
    p.emit('86','64','LDA100')
    p.label('magnitude')
    p.emit('6d','84','TST ,X: native sign')
    p.branch('2a','component_done','BPL positive component')
    p.emit('40',note='NEGA')
    p.label('component_done')
    p.emit('39',note='RTS')
    for index in (axis_call,axis_call2):
        a,raw,note=p.rows[index];p.rows[index]=[a,raw[:1]+axis.to_bytes(2,'big'),note]
    tail += p.source(0xfbdd)
    # F7CD read the positive ready flag or a negative launch command.
    # Use the original F386 polar projection and real slot index. The
    # following F0CF dispatch restores both native queue pointers.
    p = Program(0xfbdd)
    p.branch('2a','ordinary','BPL no launch')
    p.emit('1f','89','TFR A,B')
    p.emit('84','03','ANDA piece count')
    p.emit('97','0c','STA native converter count')
    p.emit('c4','18','ANDB offset 0,8,16')
    p.emit('b6','6700','LDA build bank')
    p.emit('48',note='ASLA')
    p.emit('88','63','EORA 63 selects display page 61 or 63')
    p.emit('1f','03','TFR D,U')
    p.emit('44',note='LSRA')
    p.emit('8b','34','ADDA 34 selects queue page 64 or 65')
    p.emit('97','11','STA native queue page')
    p.emit('bd','f386','JSR project and enqueue launch')
    p.emit('7e','fb34','JMP enforce native caps')
    p.label('ordinary')
    p.emit('7e','f0cf','JMP native bank selection')
    tail += p.source(0xfc00)
    (ASM / 'konami-tail.asm').write_text('; Generated physical converter; same native geometry.\n' + tail)
    # Source declarations, not post-build binary patches. Only fixed reviewed
    # instruction spans change; encoding covers opcodes, never operands.
    patches = {}
    for address, instructions in (
            (0xf2dc, [('bd','fb70')]),
            (0xf636, [('7e','fac0'),('12',''),('12','')]),
            (0xf64e, [('df','0f'),('39','')]),
            (0xf44b, [('bd','fae0'),('12','')]),
            (0xf46a, [('bd','fb10'),('12','')])):
        hook = Program(address)
        for op, args in instructions:
            hook.emit(op, args)
        for a, raw, _ in hook.rows:
            patches.update({a+i: v for i, v in enumerate(raw)})
    from survival import replace_db
    replace_db(ASM.parent/'chips/gyrussk_9.asm', patches)
    symbols=addresses()
    # Fixed reviewed main-CPU instruction spans; source assembly still produces
    # every chip. No post-build CPU binary patches or original ROM inputs.
    hooks={0x04e7:(0xc3,'CAP_COPY'),0x08ea:(0xcd,'CAP_WAIT'),
           0x32b3:(0xc3,'CAP_SELECT'),0x32cf:(0xc3,'CAP_NATIVE_SCAN'),
           0x32d4:(0xc3,'CAP_NATIVE_SCAN'),
           0x2b56:(0xdc,'CAP_CAPTURE'),0x5943:(0xc3,'CAP_BODY')}
    for number in (1,2,3):
        changes={}
        for site,(op,name)in hooks.items():
            if site//0x2000+1==number:
                changes.update({site:op,site+1:symbols[name]&255,site+2:symbols[name]>>8})
        if number==2:
            # Here A is native population22..36. CPL+37 yields36-population;
            # SRL/ADD3 matches the original count, with dead temporary C removed.
            # All initial branches clamp once; DJNZ32E2 stays the native hot loop.
            raw=bytes.fromhex('2fc625cb3fc60347c3d09bd97ea7')
            changes.update({0x32d7+i:v for i,v in enumerate(raw)})
        if number==3:
            changes[0x5933]=bullets
            changes.update({0x4855:0x07,0x4856:0x07,0x4911:0x3a,0x4912:0x3e,0x4913:0x93})
            for site,name in ((0x454c,'TUNE_AST_LAUNCH'),(0x45fa,'TUNE_AST_END'),
                              (0x4852,'TUNE_BEAM_START'),(0x4a9e,'TUNE_BEAM_END'),
                              (0x4864,'TUNE_END_PLUS'),(0x488f,'TUNE_END_MINUS')):
                target=symbols[name];op=0xc3 if site==0x45fa else 0xcd
                length=6 if site==0x4a9e else 5 if site in(0x4864,0x488f)else 3
                raw=bytes((op,target&255,target>>8))+bytes(length-3)
                changes.update({site+i:v for i,v in enumerate(raw)})
        replace_db(ASM.parent/f'chips/gyrussk_{number}.asm',changes)
    # Preserve the native difficulty index, selecting immutable native-size RAM vectors.
    from progression import ENEMY_QUARTERS
    replace_db(ASM.parent/'chips/gyrussk_3.asm',{
        0x44a2+2*i+j:v for i,source in enumerate(ENEMY_QUARTERS)
        for j,v in enumerate((0x9c00+64*((source-0x4fd2)//16)).to_bytes(2,'little'))})
    if not (ASM / 'checksum.asm').exists()or len(re.findall(r'\$[0-9A-F]{2}(?=[,\s])',(ASM/'checksum.asm').read_text()))!=156:
        checksum_source(bytes([255]) * 156)
    if not (ASM / 'checksum-extra.asm').exists():
        extra_checksum_source(bytes([255]) * 101)
    extra_checksum_values() # Reject missing/reordered definitions before assembly.


def checksum_source(values):
    assert len(values) == 156
    text = '; Generated physical diagnostic compensation; never executed.\n'
    text += ''.join('    DB ' + ','.join(f'${v:02X}' for v in values[i:i+16]) + '\n'
                    for i in range(0, len(values), 16))
    text += '    ASSERT $ == $FFF0\n'
    (ASM / 'checksum.asm').write_text(text)


def extra_checksum_source(values):
    if len(values) != len(EXTRA_CHECKSUM_ADDRESSES):
        raise ValueError('Extra checksum padding needs exactly 101 bytes')
    text = '; Generated values for existing non-executed helper padding; emits no bytes here.\n'
    text += '; Actual DB declarations stay at asserted addresses in konami-head/tail.asm.\n'
    text += ''.join(f'NOVA_CHECKSUM_{a:04X} EQU ${v:02X}\n'
                    for a, v in zip(EXTRA_CHECKSUM_ADDRESSES, values))
    (ASM / 'checksum-extra.asm').write_text(text)


def extra_checksum_values():
    definitions = re.findall(r'^NOVA_CHECKSUM_([0-9A-F]{4}) EQU \$([0-9A-F]{2})$',
                             (ASM / 'checksum-extra.asm').read_text(), re.M)
    if tuple(int(a, 16) for a, _v in definitions) != EXTRA_CHECKSUM_ADDRESSES:
        raise ValueError('Extra checksum padding definitions changed their reviewed layout')
    return bytes(int(v, 16) for _a, v in definitions)


def balance_sub(sub):
    # Never touch bootstrap DATA/code FD00..FF53 or native diagnostics/vectors.
    indices = [a-0xe000 for lo, hi in CHECKSUM_RANGES for a in range(lo, hi)]
    if len(indices) != 257 or len(set(indices)) != 257:
        raise ValueError('Checksum padding must cover 257 distinct reviewed bytes')
    current = bytes(sub[i] for i in indices)
    base_sum = sum(sub) - sum(current) + 257 * 255
    decrement = (base_sum - SUB_SUM) & 65535
    values = bytearray([255]) * 257
    for i in range(len(values)):
        n = min(255, decrement)
        values[i] -= n
        decrement -= n
    if decrement:
        raise ValueError('Physical diagnostic compensation exceeded its full 16-bit range')
    if values == current:
        return False
    checksum_source(values[:156])
    extra_checksum_source(values[156:])
    return True


def verify_heading_rows(main):
    """Expand all five compact pose bands, including alternate headings."""
    ref=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
    def word(image,addr):
        return int.from_bytes(image[addr:addr+2],'little')
    for radius in range(16):
        for table in (0x31e1,0x3b51):
            addr=table+2*radius
            old=word(ref,addr)
            offset,base=main[addr:addr+2]
            for heading in range(8 if table==0x3b51 else 1):
                i=old+word(ref,0x3b71+2*heading)
                row=heading*8 if not 0x40<=offset<0x80 else (heading//2)*8
                for angle in range(8):
                    packed=main[0x3f00+(offset|row|angle)]
                    flips=packed&0xc0
                    n=packed&63
                    if base:
                        left=(base+2*n+int(not (flips&64)))&255
                        right=left^1
                        attr=flips|(0x14 if base&64 else 0x34)
                    else:
                        left=right=n+0x60
                        attr=flips|4
                    if bytes((left,right,attr))!=ref[i+angle*3:i+angle*3+3]:
                        raise ValueError(f'Enemy pose changed at {addr:04X} heading {heading} angle {angle}')
    if main[0x3d31:0x3d49]!=ref[0x3d31:0x3d49]:
        raise ValueError('Parked enemy poses changed')


def validate(main, sub, feature, stars):
    from progression import slot_limits
    movers,bullets=slot_limits()
    private=movers-10
    call='cd' if private else 'c3'
    # The manifest declares physical storage. Active scans can be shorter.
    expected = dict(moving_slots=13, enemy_bullet_slots=10, extra_actor_start=0x9e00,
                    bullet_output_start=0x9e50, extra_output_start=0x9e80,
                    shared_output_start=0x180, copied_bytes=376,
                    code_ram=[[0x9a00, 0x9b00], [0x9b68, 0x9c00], [0x9eb0, 0x9f18],[0xa600,0xa700],[0x9680,0x9780],[0xa720,0xa7f0]])
    if feature != expected:
        raise ValueError('Unreviewed capacity-trial allocation')
    if stars != dict(maximum_positions=4, pressure_per_position=4,
                     helper_ram=[0x9eb0,0x9f18], quota_byte=0x9eac,
                     gameplay_before_auxiliary=True, planet_travel_unchanged=True):
        raise ValueError('Unreviewed adaptive-star policy or allocation')
    if sum(sub) & 65535 != SUB_SUM:
        raise ValueError('Native Konami physical diagnostic sum changed')
    # Guard each padding boundary's terminal instruction or exact pointer table.
    for start, raw in (
        (0xf779, 'fcf0b6'), (0xf7aa, 'fcfa00'),
        (0xf7ff, 'f800f900fc00fd00fd84fe54'), (0xfaaa, '08d9'),
        (0xfab7, 'bb'), (0xfad4, '5cf63b'), (0xfafb, '56f463'), (0xfb2d, 'f6f482'),
    ):
        guard = bytes.fromhex(raw)
        if sub[start-0xe000-len(guard):start-0xe000] != guard:
            raise ValueError(f'Non-executed checksum padding boundary changed at {start:04X}')
    if bytes(sub[a-0xe000] for a in EXTRA_CHECKSUM_ADDRESSES) != extra_checksum_values():
        raise ValueError('Extra physical checksum bytes differ from their assembly source')
    if sub[0x19d2:0x19d7]!=bytes.fromhex('0ec0cd373a'):
        raise ValueError('Adaptive-star respawn must retain native C0 radius base')
    for address, raw in ((0x21a4, f'06{bullets:02x}'), (0x2199, 'fd21509e'),
                         (0x5932, f'06{bullets:02x}'), (0x5937, 'fd21509e'),
                         (0x235c, f'06{private:02x}'), (0x2a7f, 'cdd19a'),
                         (0x32b3, 'c3589a'), (0x04e7, 'c3bb9a'),
                         (0x32cf, 'c3d09b'), (0x32d4,'c3d09b'),
                         (0x32d7,'2fc625cb3fc60347c3d09bd97ea7'),
                         (0x08ea,'cd8f9b'),
                         (0x08c5, 'cd009a'), (0x4a04, 'c37023'),
                         (0x23d8,'3aae91a7c0fd2698d90624cd782d'),(0x2d78,'21b0901110000e3cc9'),
                         (0x2d65,'3823'),(0x2d81,'3a0094ddae0fe607c0cdb73d'),
                         (0x2d98,'e638cb732807cb7b20030fe618b35f180b'),
                         (0x2db4,'fd7e03c608074f070707e607b36f263fcb199fe6c0ae47e63f1415ca193d'),
                         (0x3db7,'fd7e000f0f0f0fe60fc9'),
                         (0x3c52,'06047719771910fac9'), (0x08b3, 'cdb09e'), (0x0c04, 'cd2353'),
                         (0x5323,'0624afc36b56'),(0x566b,'216098110400c3dd07'),
                         (0x07dd,'771910fcc3b79e'),
                         (0x1b6a, 'cd282c2100991101993600edb0'),
                         (0x2c28, 'af21509e110400060acd799b0e38c9'),
                         (0x5a18,'110703cde65a'),(0x5a3e,'111005cde65a'),
                         (0x5c22,'c35f5a35f5237ecdd35af1c83d06004f5d5423edb0c93200c13280c0c9'),
                         (0x5bcd,'c60ffe15'),
                         (0x5dd4,'3af909c35b5c'), (0x09f9,'24'),
                         (0x5152,'af321f96c35b5c00'), (0x0e69,'cd5251cd9e5d'),
                         (0x39b9,'1110000104002680'), (0x39f1,'dd19d910d0c9'),
                         (0x0922,'f5cdef56012f00cdc714'),
                         # Restore the selected save and its formation policy before preview.
                         (0x1fd9,'11009601200062693a6296a7280109edb0cddb9a'),
                         (0x0b45,'cd430eaf326996cd665faf'),
                         (0x2115,'326296c9'), (0x5f53,'211090111190af77019f03cdf320cd665f180d1101966268770e5fedb0c31521'),
                         (0x14c4,'01390021009b11019b75edb06068229c9ec9'),
                         (0x2c82,'d587679fa36f160029300119c3a93c0000'),
                         (0x2da9,'cb00cb009204d2ad2d67c9'),
                         (0x2df7,'7afe207c30b0bb38ad0493bb30fbcb0018a0000003'),
                         (0x238a, '11b09e016800edb0cde69b0000cd4933')):
        if main[address:address+len(bytes.fromhex(raw))] != bytes.fromhex(raw):
            raise ValueError(f'Capacity hook changed at{address:04X}')
    verify_heading_rows(main)
    from survival import PARKED_SHOT_SELECTOR
    if main[0x5ae6:0x5b53]!=PARKED_SHOT_SELECTOR:
        raise ValueError('Asteroid-block/parked-shot selector changed')
    # Z80 LDI decrements BC and sets P/V while bytes remain. Enter at
    # the suffix of a 16-byte block for the compiled number of shot views.
    first=0x20f1+2*((-4*bullets)%16)
    if main[0x20f1:0x2115]!=bytes.fromhex('eda0'*16+'eaf120c9'):
        raise ValueError('Extra view copy loop changed')
    # The limit must reduce actual work, not merely admission. These are raw
    # Z80 declarations stored as data in the Konami ROM, before RAM bootstrap.
    for offset, raw in ((0x1886,call+'4659'),(0x189b,call+'c35bc021839e'),
                        (0x188e,f'21809e06{private:02x}c35a59'), (0x18a2,f'06{private:02x}c3c35b00000000'),
                        (0x19b0,f'06{bullets:02x}'), (0x19f3,'c3523c'),
                        (0x18ab,'3a0e9bfe033fd03a989efe02c9000000'), (0x1933,'0603'),
                        (0x18bb,f'eda01e8021509e01{4*bullets:02x}00cd{first & 255:02x}{first >> 8:02x}1eb02e800e18c30121')):
        if sub[offset:offset+len(bytes.fromhex(raw))] != bytes.fromhex(raw):
            raise ValueError(f'Reduced-pool scan/copy changed at physical{0xe000+offset:04X}')
    converter=Program(0xf790)
    converter.emit('b6','67fd');converter.branch('26','skip','death flag')
    converter.emit('86',f'{bullets:02x}');converter.emit('97','0c');converter.emit('bd','f386')
    if bullets>=9:
        converter.branch('20','extra','skip death branch')
        converter.label('skip');converter.emit('33','c8'+('28' if bullets==10 else '24'))
        converter.label('extra');converter.emit('33','48' if bullets==10 else '4c')
    else:
        converter.label('skip');converter.emit('1f','30');converter.emit('c6','b0')
        converter.emit('1f','03');converter.emit('12')
    converter.emit('86','03');converter.emit('97','0c');converter.emit('7e','fa00')
    # Verify exactly the converter bytes. F7AA begins the independently
    # checked compensation span. A DEFS fill argument is not an opcode.
    raw=b''.join(row[1] for row in converter.resolved_rows())
    if converter.pc!=0xf7aa or sub[0x1790:0x17aa]!=raw:
        raise ValueError('Renderer must convert the configured shots, then all three paired views at 01B0')
    wrapper=Program(0xfac0)
    for op,args in (('de','0f'),('34','40'),('33','c868'),('bd','f790'),
                    ('35','40'),('df','0f'),('33','c820'),('7e','f63b')):
        wrapper.emit(op,args)
    raw=b''.join(row[1]for row in wrapper.rows)
    if sub[0x1ac0:0x1ac0+len(raw)]!=raw:
        raise ValueError('Added-object renderer must start exactly at shared0180')
    from progression import compiled_actor_target
    batch_count=0x234e if compiled_actor_target()==0x4905 else 0x234b
    for address,raw in ((0x09bb,'3a209e'),(0x4527,'3a6e90a7c03a209ea7c03a00903cc018085f3a2f9bfe187bc9'),
                        (0x45a3,'0f0f0f0fe60ec60a6f26467efd7701472c7efd7702cb67c8fd770604fd7005'
                                '2100907e3cc02c7efd9603c604fe09d03e28fd9600c604fe09d02d36f0c9'),
                        (0x4541,'dd21209efd21909e'),(0x457c,'dd21209efd21909e'),
                        (0x5cec,'3a939e'),(batch_count,'060a'+call+'5e23')):
        if main[address:address+len(bytes.fromhex(raw))]!=bytes.fromhex(raw):
            raise ValueError(f'Dedicated asteroid ownership/controller changed at{address:04X}')
    canonical_main=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
    if main[0x5b79:0x5b9e]!=canonical_main[0x5b79:0x5b9e]:
        raise ValueError('Player sweep must not change enemy-bullet/ship collision')
    for lo,hi in ((0x3804,0x381c),(0x3831,0x3865),(0x38ef,0x3909),
                  (0x3938,0x396d),(0x3a37,0x3a6a)):
        if main[lo:hi]!=canonical_main[lo:hi]:
            raise ValueError(f'Native travel/death star producer changed at{lo:04X}')
    canonical_sub=(ROOT/'src/originals/build/cpu-sub-physical.bin').read_bytes()
    native=bytearray(canonical_sub[0x12dc:0x148b])
    hook=Program(0xf2dc);hook.emit('bd','fb70')
    native[:3]=hook.rows[0][1]
    for address,target in ((0xf44b,'fae0'),(0xf46a,'fb10')):
        hook=Program(address);hook.emit('bd',target);hook.emit('12')
        raw=b''.join(row[1]for row in hook.rows)
        native[address-0xf2dc:address-0xf2dc+4]=raw
    if sub[0x12dc:0x148b]!=native:
        raise ValueError('Native polar geometry or reviewed star-admission hooks changed')
    from progression import CONFIG, encode_density
    density=encode_density(json.loads(CONFIG.read_text()))
    if sub[0x1d00:0x1d84]!=density:
        raise ValueError('Compiled density controls differ from progression.json')
    from encounter_tuning import validate_image
    encounter_checks=validate_image(main,sub,addresses())
    return encounter_checks+[f'Active scans: {movers} ordinary movers plus dedicated asteroid, {bullets} enemy bullets. Same 36 identities and player volleys',
            'Death completion: clear all10 relocated shot pictures and extended projectile identities before native14-particle erase; added attackers retain native return/barrier ownership',
            f'Density API: effective center and three entry caps up to {movers}, enemy shots up to {bullets}. Existing ownership and chance-fire veto retained',
            'Konami physical sumFEE8 retained; two on-board CPUs bootstrap1232 Z80 bytes including A600..A6FF, A720..A7EF and9680..977F; unchanged native diagnostics/vectors',
            'Checksum compensation: 257 distinct non-executed bytes cover every 16-bit adjustment (257*255=65535); FF54..FFEF plus101 existing helper-padding bytes at '+','.join(f'{lo:04X}..{hi-1:04X}' for lo,hi in EXTRA_CHECKSUM_SPANS)+'; terminal instruction/table guards and emitted values verified; bootstrap code/DATA untouched',
            'Combat/chance stars:4 to0 animated positions with moving-record/bullet pressure; chance clears36 unused parked-view radii; gameplay converted first; native travel and regular-death stars retained',
            f'Native 312 ordered sprite-copy bytes plus {4*bullets+24} in two segments at 0180 and 01B0. All three private views retained']
