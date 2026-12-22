"""Source-built eight-bit life counter and bounded native-tile HUD guards."""
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
FEATURE={'counter':0x9600,'player_saves':[0x9620,0x9640],'maximum':255,
         'saturating_awards':True,'saturating_debits':True,'yellow_digits':17,
         'ship_cells':[0x877e,0x877f,0x879e,0x879f],
         'ship_bank':1,'ship_codes':[0xf2,0xf4,0xee,0xf3],'ship_y_offset_pixels':4,
         'number_cells':[0x875f,0x873f,0x871f],
         'display':'spare_ships_left_aligned', 'public_draw':0x42ee, 'erase':0x42dc}
def validate(main,feature):
    if feature!=FEATURE:raise ValueError('Unreviewed life counter/HUD allocation')
    guards={0x091a:'211d963680cd4c16f5',
            0x164c:'2e007ea7c835c9',
            0x09a0:'cdfd54',0x42dc:'01110c111f00219e86af7723771910fa1841',
            0x42ee:'cddc423a6996a7c821f2f4227e871801',
            0x531d:'cdbd07c8e7c9',0x062c:'ee42',0x4c57:'cdfd54',0x54ac:'3a0096a7c83dc9',0x54fd:'cd430ec3dc42',
            0x42fe:'c7',0x42ff:'21eef3229e87212222227e83229e83',0x430e:'115f87',0x432f:'6068227e83229e83c9',
            0x06ee:'c2fe42'}
    for address,expected in guards.items():
        if main[address:address+len(bytes.fromhex(expected))]!=bytes.fromhex(expected):
            raise ValueError(f'Life counter/HUD guard changed at{address:04X}')
    # Both source-built native tables and the existing relocated player selector
    # are authoritative; no original CPU ROM input or checksum is consulted.
    native=(ROOT/'src/originals/build/cpu-main.bin').read_bytes()
    for address,size in ((0x1653,15),(0x4bf3,13)):
        if main[address:address+size]!=native[address:address+size]:
            raise ValueError('Life threshold table changed')
    if bytes.fromhex('cdc00613131aedb1')not in main[0x1617:0x164c]:
        raise ValueError('Life thresholds must use the selected relocated score')
    if bytes.fromhex('2e007e3cc8771606ffc3a45d')not in main[0x1617:0x164c]:
        raise ValueError('Life awards must saturate before writing or notifying')
    return ['Life counter:8-bit0..255, saturating extra lives and zero-safe death debit; native per-player saves and threshold tables retained',
            'Life HUD:one native-art ship centered with yellow spare count0..254; four private shifted glyphs in existing bank1 title allocation; explicit initials erase; no new RAM; native checksum failure branch06EE resets via42FE']

