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
    guards={0x59bd:'cdf34b',0x4bf3:'473a00c10f0f788f324394c9',
            0x1565:'16013a4394c60f5fff',
            0x1617:'3a6996a7c83a4394a7c8215316cf4fcdc006131a47131aa8e60fa80f0f0f0f',
            0x1636:'2104969627b9d87e8127772e007e3cc877c35716',
            0x1653:'002550751606ffc3a45d',
            0x091a:'2d7ee68037cd4a16f5',
            0x164a:'1f77',
            0x164c:'2e007ea7c835c9',
            0x09a0:'cd5c3c',0x3c5c:'cdfd54',0x42dc:'01111211dfff219e87af7723771910fa1841',
            0x42ee:'cd733d3a6996a7c821f2f4227e871801',
            0x531d:'cdbd07c8e7c9',0x062c:'ee42',0x4c57:'cdfd54',0x54ac:'3a0096a7c83dc9',0x54fd:'cd430ec3dc42',
            0x42fe:'c7',0x42ff:'21eef3229e87212222227e83229e83',0x430e:'115f87',0x432f:'6068227e83229e83c9',
            0x06ee:'c2fe42'}
    for address,expected in guards.items():
        if main[address:address+len(bytes.fromhex(expected))]!=bytes.fromhex(expected):
            raise ValueError(f'Life counter/HUD guard changed at{address:04X}')
    # All four records share the same attract-screen position and ink.
    for pos, text in zip((0x1e32,0x47fe,0x0810,0x25db),
                         ('NO BONUS LIVES','LIFE EVERY 25000 PTS','LIFE EVERY 50000 PTS','LIFE EVERY 75000 PTS')):
        glyphs=dict(zip(' NEVLIRFYPOSTUB0257',bytes.fromhex('83470fae8b486d93a7fab13739f5b56e8f7692')))
        expected=bytes((0x16,0x87,5))+bytes(glyphs[c] for c in text.center(20))+bytes([0x9e])
        if main[pos:pos+24]!=expected:
            raise ValueError(f'Extra life rule text changed at {pos:04X}')
    return ['Life counter: 0..255, saturating awards and zero-safe debits. SW2:4 and SW3:2 select none or every 25K/50K/75K with per-player milestones.',
            'Life HUD:one native-art ship centered with yellow spare count0..254; four private shifted glyphs in existing bank1 title allocation; explicit initials erase; no new RAM; native checksum failure branch06EE resets via42FE']

