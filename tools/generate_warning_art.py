"""Emit formation path diagrams into the explicitly owned tile cells.

No ROM input or binary patching. Edits become commented graphics assembly.
"""
import json,re
from pathlib import Path
from entry_formations import FAMILIES, arrows, bonus_icon_index, encode_glyph, profile, write_entrance_tables

ROOT=Path(__file__).resolve().parents[1]
# Upright miniatures traced from the native routes. Enlarge the occupied
# area to tile size and keep the main turns, including both streams when
# paired. Bold points mark bends that would merge at one pixel per ship.
# The neighbouring arrow carries the actual bearing after randomization.
BASE_CODES = dict(zip(FAMILIES, (1,4,6,9,12,14)))
VARIANT_CODES = dict(zip(FAMILIES, (1,4,16,39,52,56)))

# Tile -> short name and eight scanlines. Use formation_indicator_guide.py
# after building to compare these with the paths of the individual ships.
ROUTES = {
 # Regular Neptune and Uranus
 1: ('Branch and connect', (
    '##....##',
    '##....##',
    '.##..##.',
    '..####..',
    '...##...',
    '...##...',
    '...##...',
    '...##...')),
 # Cross at (2,4) with all four diagonal arms visible around the loop.
 4: ('Curly Q', (
    '...#....',
    '..#.....',
    '.#..##..',
    '.#.#..#.',
    '..#...#.',
    '.#.###..',
    '..#....#',
    '...####.')),
 # Regular Saturn. The detached entry dot leads into a short angled flick.
 9: ('Short hook', (
    '##......',
    '##......',
    '........',
    '.##.....',
    '..##..##',
    '...##.##',
    '....###.',
    '.....#..')),
 # Keep the long right sweep continuous and turn the tip back into the bowl.
 39: ('Long hook', (
    '....##..',
    '.....##.',
    '......##',
    '..##..##',
    '.#.##.##',
    '##....#.',
    '.##..##.',
    '..####..')),
 # Regular Jupiter. The high route folds under the arch on the right.
 # The low route winds out of the lower left coil into a broad rising arc.
 6: ('High curl', (
    '..###...',
    '.#...#..',
    '#.....#.',
    '#..#...#',
    '.##..##.',
    '.....#..',
    '......#.',
    '.....##.')),
 # Cursive D. Leave one clear row between the stem and the top flourish.
 16: ('Low curl', (
    '..####..',
    '.#....#.',
    '....#..#',
    '...#...#',
    '.###...#',
    '#..#..#.',
    '#.#..#..',
    '.####...')),
 # Regular Mars
 12: ('Twin loops', (
    '...####.',
    '..#....#',
    '..#....#',
    '.####..#',
    '#.#..#.#',
    '#..####.',
    '.#...#..',
    '..###...')),
 52: ('Loop back', (
    '...###..',
    '..#...#.',
    '.......#',
    '....##.#',
    '......#.',
    '#..###.#',
    '.#....#.',
    '..####..')),
 # Regular Earth
 14: ('Twin dips', (
    '##....##',
    '##....##',
    '........',
    '.##..##.',
    '.##..##.',
    '........',
    '..####..',
    '..####..')),
 56: ('Center rise', (
    '###..###',
    '#......#',
    '#......#',
    '........',
    '##....##',
    '.##..##.',
    '..####..',
    '........')),
 # Bonus Neptune
 67: ('Overpass', (
    '..####..',
    '.##..##.',
    '##....##',
    '.#....#.',
    '.#....#.',
    '..#..#..',
    '...##...',
    '.##..##.')),
 75: ('Double dip', (
    '.......#',
    '#.....##',
    '.#....#.',
    '..#..##.',
    '...##.#.',
    '#....#..',
    '.#..#...',
    '..##....')),
 # Bonus Uranus
 88: ('Diagonal loops', (
    '#.......',
    '#.##....',
    '##.#....',
    '###.....',
    '.#...##.',
    '..#.#.#.',
    '...###..',
    '.....###')),
 92: ('Orbit', (
    '..####..',
    '.#....#.',
    '#......#',
    '#......#',
    '#......#',
    '.#....##',
    '..####.#',
    '......##')),
 # Bonus Saturn
 106: ('Spiral', (
    '....###.',
    '..##....',
    '.#....#.',
    '.#..##.#',
    '#..#.#.#',
    '#...###.',
    '.#..#...',
    '..##....')),
 109: ('Hourglass', (
    '##....##',
    '..####..',
    '..#..#..',
    '...##...',
    '..#..#..',
    '...##...',
    '..#..#..',
    '##....##')),
 # Bonus Jupiter
 112: ('Twin arches', (
    '.#....#.',
    '#.#..#.#',
    '#.#..#.#',
    '..#..#..',
    '...##...',
    '...##...',
    '........',
    '........')),
 119: ('Dome', (
    '..####..',
    '.#....#.',
    '#.#..#.#',
    '#.#..#.#',
    '##....##',
    '..#..#..',
    '..#..#..',
    '...##...')),
 # Bonus Mars
 129: ('Side split', (
    '......##',
    '......#.',
    '.###..#.',
    '#...###.',
    '#...###.',
    '.###..#.',
    '......#.',
    '......##')),
 134: ('Diamond', (
    '########',
    '...##...',
    '..#..#..',
    '.######.',
    '.#....#.',
    '..#..#..',
    '...##...',
    '...##...')),
 # Bonus Earth
 144: ('Nested loop', (
    '.######.',
    '##....##',
    '.#.##.#.',
    '.#.#..#.',
    '.#.##.#.',
    '..####..',
    '..#..#..',
    '##....##')),
 149: ('Crescent', (
    '#..####.',
    '.##....#',
    '..###..#',
    '.##.....',
    '.##.....',
    '..###..#',
    '.##....#',
    '#..####.')),
}

BONUS_CODES = {
 'Neptune': (67,75), 'Uranus': (88,92), 'Saturn': (106,109),
 'Jupiter': (112,119), 'Mars': (129,134), 'Earth': (144,149),
}


def bonus_art(f):
 code = BONUS_CODES[f['planet']][(f['batch']-1) % 2]
 name, rows = ROUTES[code]
 return name.lower().replace(' ', '_'), code, rows


def icon_banks(formations):
 # Layout bit 2 adds four. Cross and fan never need a second shape,
 # so the four regular variants use slots 6..9. Bonus waves use all 12.
 regular = [BASE_CODES[k] for k in FAMILIES] + [VARIANT_CODES[k] for k in FAMILIES[2:]] + [0, 0]
 bonus = [None] * 12
 for f in formations:
  if not f['chance']:
   continue
  slot = bonus_icon_index(f)
  name, code, rows = bonus_art(f)
  if f['glyph_code'] != code or f['glyph'] != shape_pixels(rows) or f['formation_type'] != 'chance_'+name:
   raise ValueError(f'Bonus route {f["id"]} has stale warning art')
  if bonus[slot] not in (None, code):
   raise ValueError('Conflicting bonus indicator slot')
  bonus[slot] = code
 if (None in bonus or len(set(regular[:10]+bonus)) != 22
     or len({encode_glyph(f['glyph']) for f in formations}) != 22):
  raise ValueError('Expected ten combat and twelve bonus indicators')
 return regular, bonus


def shape_pixels(rows):
 return [[3 if c=='#' else 0 for c in row] for row in rows]


def main():
 asm=ROOT/'src/gyruss-nova/asm';path=asm/'formation-catalog.json'
 doc=json.loads(path.read_text())
 for f in doc['formations']:
  # Keep the coarse stream family as geometry metadata. Bonus artwork
  # identifies the selected route even when two routes have the same layout.
  if f['paired']:family='cross' if f['inner'] else 'pincer'
  elif f['planet']=='Uranus' and not f['chance']:family='fan'
  elif f['planet']=='Mars':family='zigzag'
  elif f['route'][0][0] in (32,80,96):family='sweep'
  else:family='column'
  f['icon_family']=family
  f['icon_variant']=int(not f['chance'] and f['id'] in (9,11,13,15,18,19,21,23))
  # Saturn's two routes are both sweeps even if their first segment differs.
  if not f['chance'] and 8<=f['id']<12:f['icon_family']=family='sweep'
  if f['chance']:
   name, code, rows = bonus_art(f)
   f['glyph_code']=code
   f['formation_type']='chance_'+name
   f['glyph']=shape_pixels(rows)
  else:
   f['glyph_code']=(VARIANT_CODES if f['icon_variant']else BASE_CODES)[family]
   f['formation_type']=f['planet'].lower()+('_b'if f['icon_variant']else '_a')
   f['glyph']=shape_pixels(ROUTES[f['glyph_code']][1])
 path.write_text(json.dumps(doc,indent=2)+'\n')
 changes={}
 for code,pixels in zip([f['glyph_code']for f in doc['formations']]+doc['arrow_codes'],[f['glyph']for f in doc['formations']]+arrows()):
  for i,v in enumerate(encode_glyph(pixels)):changes[(code+256)*16+i]=v
 p=asm/'graphics/gyrussk_4.asm';lines=[]
 for line in p.read_text().splitlines():
  m=re.match(r'(\s*DB )((?:\$[0-9A-F]{2},?)+)(\s*; \$([0-9A-F]{4}).*)',line)
  if m:
   start=int(m[4],16);values=[int(x[1:],16)for x in m[2].split(',')]
   line=m[1]+','.join(f'${changes.get(start+i,v):02X}'for i,v in enumerate(values))+m[3]
  lines.append(line)
 p.write_text('\n'.join(lines)+'\n')
 p=asm/'chips/gyrussk_1.asm';source=p.read_text();start=source.index('ENTRY_WARNING_GLYPH_MAP:')+len('ENTRY_WARNING_GLYPH_MAP:');end=source.index('    ASSERT $ == $0410',start)
 values=[profile(f,formation_speed_percent=100)for f in doc['formations']if not f['id']&2]
 source=source[:start]+'\n'+''.join('    DB '+','.join(f'${v:02X}'for v in values[i:i+16])+'\n'for i in range(0,24,16))+source[end:]
 for name,codes in zip(('ENTRY_REGULAR_ICONS:', 'ENTRY_BONUS_ICONS:'),icon_banks(doc['formations'])):
  lo=source.index(name)+len(name)
  hi=source.index('\n',lo+1)
  source=source[:lo]+'\n    DB '+','.join(f'${v:02X}'for v in codes)+source[hi:]
 p.write_text(source)
 write_entrance_tables(asm, doc['formations'])

if __name__=='__main__':main()
