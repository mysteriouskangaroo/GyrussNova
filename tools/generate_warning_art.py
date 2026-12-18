"""Emit simple formation silhouettes into the explicitly owned tile cells.

No ROM input or binary patching. Edits become commented graphics assembly.
"""
import json,re
from pathlib import Path
from entry_formations import arrows,encode_glyph,profile,flags

ROOT=Path(__file__).resolve().parents[1]
SHAPES={
 'pincer': ('##....##','##....##','........','.##..##.','.##..##.','........','..####..','..####..'),
 'fan': ('...##...','...##...','........','.##..##.','.##..##.','........','##....##','##....##'),
 'column': ('...##...','...##...','........','...##...','...##...','........','...##...','...##...'),
 'sweep': ('....##..','....##..','........','.##.....','.##.....','........','..##....','..##....'),
 'zigzag': ('.##.....','.##.....','........','....##..','....##..','........','.##.....','.##.....'),
 'cross': ('...##...','...##...','........','##....##','##....##','........','...##...','...##...'),
 'column_b': ('##......','##......','...##...','...##...','......##','......##','...##...','...##...'),
 'sweep_b': ('..####..','..#.....','..#.....','..###...','....#...','....#...','..###...','........'),
 'zigzag_b': ('##....##','.##..##.','..####..','........','..####..','.##..##.','##....##','........'),
 'pincer_b': ('###..###','#......#','#......#','........','##....##','.##..##.','..####..','........'),
}
BASE_CODES = dict(zip(('cross','fan','column','sweep','zigzag','pincer'),(1,4,6,9,12,14)))
VARIANT_CODES = dict(zip(('cross','fan','column','sweep','zigzag','pincer'),(1,4,16,39,52,56)))

def main():
 asm=ROOT/'src/gyruss-nova/asm';path=asm/'formation-catalog.json'
 doc=json.loads(path.read_text())
 for f in doc['formations']:
  # A consistent icon denotes stream/layout family; equivalent rotated batches
  # keep the same symbol rather than pretending to be48 unrelated tiny paths.
  if f['paired']:family='cross' if f['inner'] else 'pincer'
  elif f['planet']=='Uranus' and not f['chance']:family='fan'
  elif f['planet']=='Mars':family='zigzag'
  elif f['route'][0][0] in (32,80,96):family='sweep'
  else:family='column'
  f['icon_family']=family
  f['icon_variant']=int(not f['chance'] and f['id'] in (9,11,13,15,18,19,21,23))
  # Saturn's two routes are both sweeps even if their first segment differs.
  if not f['chance'] and 8<=f['id']<12:f['icon_family']=family='sweep'
  f['glyph_code']=(VARIANT_CODES if f['icon_variant']else BASE_CODES)[family]
  f['formation_type']=(f['planet'].lower()+('_b'if f['icon_variant']else '_a')) if not f['chance'] else 'chance_'+family
  shape=family+('_b'if f['icon_variant']else '')
  f['glyph']=[[3 if c=='#' else 0 for c in row] for row in SHAPES[shape]]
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
 lo=source.index('ENTRY_BIN_TABLE_LOW:')+len('ENTRY_BIN_TABLE_LOW:');hi=source.index('    ASSERT $ == $154C',lo)
 families=('cross','fan','column','sweep','zigzag','pincer')
 icon_codes=[bank[family]for bank in (BASE_CODES,VARIANT_CODES)for family in families]
 source=source[:lo]+'\n    DB '+','.join(f'${v:02X}'for v in icon_codes)+'\n'+source[hi:]
 p.write_text(source)
 (asm/'warnings/flags.asm').write_text('; Source-proven storage transforms/origins; bit2 selects regular type B.\n'+''.join('    DB '+','.join(f'${flags(f):02X}'for f in doc['formations'][i:i+16])+'\n'for i in range(0,48,16))+'    ASSERT $ == $577E\n')

if __name__=='__main__':main()
