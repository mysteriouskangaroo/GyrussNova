"""Compile the combined logo and private HUD ship into existing reserved tiles.

No supplied ROM or generated image is an input. The224x56 pen matrix is the
authoring source. Reuse only the original title's reserved bank1 codes.
"""
import json,re
from pathlib import Path
from entry_formations import encode_glyph

ROOT=Path(__file__).resolve().parents[1]
ASM=ROOT/'src/gyruss-nova/asm'
CONFIG=ASM/'title-logo.json'

def compile_logo():
 d=json.loads(CONFIG.read_text());catalog=json.loads((ASM/'formation-catalog.json').read_text())
 if (d['format'],d['width'],d['height'])!=(1,224,56):raise ValueError('Logo must fit the native28x7 title cells')
 rows=d['pixels']
 if len(rows)!=56 or any(len(r)!=224 or set(r)-set('0123')for r in rows):raise ValueError('Logo requires224x56 two-bit source pens')
 #2F is the native all-zero bank1 tile.83 is NOT blank artwork in bank1:
 # the native erase routine makes it black through color20. Preserve both.
 available=iter(c for c in catalog['title_codes']if c not in(0x2f,0x83))
 glyphs={};seen={bytes(16):0x2f};table=[]
 # Native058F reads rightmost column first, then seven rows downward.
 for col in range(28):
  for row in range(7):
   x=(27-col)*8;y=row*8
   glyph=encode_glyph([[int(p)for p in line[x:x+8]]for line in rows[y:y+8]])
   if glyph not in seen:
    code=next(available,None)
    if code is None:raise ValueError('Combined logo exceeds the143 assignable native title codes')
    seen[glyph]=code;glyphs[code]=glyph
   table.append(seen[glyph])
 return bytes(table),glyphs

def original_tile_data():
 """Read canonical graphics assembly declarations, never supplied ROMs."""
 source=ROOT/'src/originals/asm/graphics/gyrussk_4.asm';data={}
 for line in source.read_text().splitlines():
  m=re.match(r'\s*DB ((?:\$[0-9A-F]{2},?)+)\s*; \$([0-9A-F]{4})',line)
  if m:
   start=int(m[2],16)
   for i,v in enumerate(m[1].split(',')):data[start+i]=int(v[1:],16)
 return bytes(data[i]for i in range(8192))

def original_title_glyphs():
 raw=original_tile_data();codes=json.loads((ASM/'formation-catalog.json').read_text())['title_codes']
 return {c:raw[(256+c)*16:(257+c)*16]for c in codes}

def life_ship_glyphs():
 """Move a private copy of the native HUD ship down4px within its16px box."""
 from export_graphics import tile
 raw=original_tile_data();pixels=[[0]*16 for _ in range(16)]
 for row,col,code in ((0,0,0xf2),(0,1,0x68),(1,0,0x61),(1,1,0x1f)):
  native=tile(raw,code)
  for y in range(8):
   for x in range(8):pixels[row*8+x][col*8+7-y]=native[y][x]
 if any(any(row)for row in pixels[12:]):raise ValueError('HUD ship shift would clip native pixels')
 pixels=[[0]*16 for _ in range(4)]+pixels[:12]
 # Four unassigned codes within the existing reserved bank1 title allocation.
 _,logo=compile_logo();codes=(0xee,0xf2,0xf3,0xf4)
 owned=json.loads((ASM/'formation-catalog.json').read_text())['title_codes']
 if not set(codes)<=set(owned) or set(codes)&set(logo):raise ValueError('HUD ship overlaps combined logo art')
 return {code:encode_glyph([r[col*8:col*8+8]for r in pixels[row*8:row*8+8]])
         for code,row,col in ((0xee,0,0),(0xf2,0,1),(0xf3,1,0),(0xf4,1,1))}

def hud_glyphs():
 art=life_ship_glyphs()
 # Bank 1, inside the reserved title pool. Bank 0 remains intact.
 owned=json.loads((ASM/'formation-catalog.json').read_text())['title_codes']
 marks={0xf5,0xf6,0xf8,0xf9}
 if not marks.issubset(owned) or marks & (set(compile_logo()[1]) | set(art)):
  raise ValueError('Trip slash or ending equals sign conflicts with the logo or HUD ship')
 art[0xf5]=encode_glyph([[3*int(6<=x+y<=7) for x in range(8)]for y in range(8)])
 art[0xf6]=encode_glyph([[3*int(y in (2,5) and 1<=x<=6) for x in range(8)]for y in range(8)])
 # Two remaining private cells, selected only by the time report.
 for code, dots in ((0xf8,(5,6)),(0xf9,(1,2,5,6))):
  art[code]=encode_glyph([[3*int(y in dots and x in (3,4)) for x in range(8)] for y in range(8)])
 return art

def guide_clock_glyphs():
 """Left half of the 16px clock, reflected by bank 1's horizontal flip."""
 doc=json.loads((ASM/'formation-catalog.json').read_text())
 codes=(0x97,0x9b)
 used=set(doc['arrow_codes']) | {f['glyph_code'] for f in doc['formations']}
 if not set(codes) <= set(doc['owned_codes'])-used-set(doc['title_codes']):
  raise ValueError('Attract clock conflicts with a formation, arrow or title')
 # The hour marks and hands use the light pen against a black dial.
 half=(
  '00000111',
  '00011133',
  '00133002',
  '01300000',
  '01302000',
  '13002200',
  '13000220',
  '13200022',
  '13200002',
  '13000000',
  '13000000',
  '01300000',
  '01300000',
  '00133002',
  '00011133',
  '00000111',
 )
 return {code:encode_glyph([[int(p) for p in row] for row in half[start:start+8]])
         for code,start in zip(codes,(0,8))}

def replace_source_bytes(path,changes):
 consumed=set();out=[]
 for line in path.read_text().splitlines():
  m=re.match(r'(\s*DB )((?:\$[0-9A-F]{2},?)+)(\s*; \$([0-9A-F]{4}).*)',line)
  if m:
   start=int(m[4],16);values=[int(v[1:],16)for v in m[2].split(',')]
   consumed.update(a for a in range(start,start+len(values))if a in changes)
   line=m[1]+','.join(f'${changes.get(start+i,v):02X}'for i,v in enumerate(values))+m[3]
  out.append(line)
 if consumed!=set(changes):raise ValueError('Title changes escape explicitly addressed DB source')
 text='\n'.join(out)+'\n'
 if path.read_text()!=text:path.write_text(text)

def generate():
 table,glyphs=compile_logo()
 replace_source_bytes(ASM/'chips/gyrussk_2.asm',{0x3398+i:v for i,v in enumerate(table)})
 art=original_title_glyphs();art.update(glyphs);art.update(hud_glyphs());art.update(guide_clock_glyphs())
 replace_source_bytes(ASM/'graphics/gyrussk_4.asm',{
  (256+c)*16+i:v for c,glyph in art.items()for i,v in enumerate(glyph)})

def validate_image(chips):
 table,glyphs=compile_logo();main=chips['gyrussk.2'];graphics=chips['gyrussk.4']
 if main[0x1398:0x145c]!=table:raise ValueError('Combined title map differs from source pixels')
 for code,glyph in glyphs.items():
  if graphics[(256+code)*16:(257+code)*16]!=glyph:raise ValueError('Combined title glyph differs from source pixels')
 hud=hud_glyphs()
 for code,glyph in hud.items():
  if graphics[(256+code)*16:(257+code)*16]!=glyph:raise ValueError('HUD ship, trip slash or equals sign differs from source pixels')
 for code,glyph in guide_clock_glyphs().items():
  if graphics[(256+code)*16:(257+code)*16]!=glyph:raise ValueError('Attract clock artwork differs from its source')
 for code,glyph in original_title_glyphs().items():
  if code not in glyphs and code not in hud and graphics[(256+code)*16:(257+code)*16]!=glyph:raise ValueError('Unassigned native title/clear artwork changed')
 if graphics[:4096]!=original_tile_data()[:4096]:raise ValueError('Native bank0 font/ship artwork changed')
 return ['Combined GYRUSS NOVA logo:196 native cells,135 logo plus8 private HUD glyphs within143 assignable reserved title codes; empty2F, clear83 and native bank0 art unchanged']

if __name__=='__main__':generate()
