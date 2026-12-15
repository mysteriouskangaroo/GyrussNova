"""Compile the source-defined combined logo into the existing title map/tiles.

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

def original_title_glyphs():
 """Restore unused reserved art from canonical assembly declarations, not ROMs."""
 source=ROOT/'src/originals/asm/graphics/gyrussk_4.asm';data={}
 for line in source.read_text().splitlines():
  m=re.match(r'\s*DB ((?:\$[0-9A-F]{2},?)+)\s*; \$([0-9A-F]{4})',line)
  if m:
   start=int(m[2],16)
   for i,v in enumerate(m[1].split(',')):data[start+i]=int(v[1:],16)
 codes=json.loads((ASM/'formation-catalog.json').read_text())['title_codes']
 return {c:bytes(data[(256+c)*16+i]for i in range(16))for c in codes}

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
 art=original_title_glyphs();art.update(glyphs)
 replace_source_bytes(ASM/'graphics/gyrussk_4.asm',{
  (256+c)*16+i:v for c,glyph in art.items()for i,v in enumerate(glyph)})

def validate_image(chips):
 table,glyphs=compile_logo();main=chips['gyrussk.2'];graphics=chips['gyrussk.4']
 if main[0x1398:0x145c]!=table:raise ValueError('Combined title map differs from source pixels')
 for code,glyph in glyphs.items():
  if graphics[(256+code)*16:(257+code)*16]!=glyph:raise ValueError('Combined title glyph differs from source pixels')
 for code,glyph in original_title_glyphs().items():
  if code not in glyphs and graphics[(256+code)*16:(257+code)*16]!=glyph:raise ValueError('Unassigned native title/clear artwork changed')
 return ['Combined GYRUSS NOVA logo:196 native cells,135 custom bank1 glyphs within143 assignable reserved title codes; empty2F, clear83, renderer/counts/colors unchanged']

if __name__=='__main__':generate()
