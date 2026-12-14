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
}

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
  f['glyph_code']={'cross':1,'fan':4,'column':6,'sweep':9,'zigzag':12,'pincer':14}[family]
  f['glyph']=[[3 if c=='#' else 0 for c in row] for row in SHAPES[family]]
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
 values=[profile(f)for f in doc['formations']if not f['id']&2]
 source=source[:start]+'\n'+''.join('    DB '+','.join(f'${v:02X}'for v in values[i:i+16])+'\n'for i in range(0,24,16))+source[end:]
 packed=[]
 for f in doc['formations']:
  if f['id']&2:continue
  a,b,c,d=f['entry_rotation_bins'];bias=f['entry_bin_bias']
  assert(c,d)==(a+128,b+128)and a%8==b%8==bias and bias in(0,4)
  assert f['entry_rotation_bins']==doc['formations'][f['id']^2]['entry_rotation_bins']
  packed.append((a-bias)//8+16*((b-bias)//8))
 for label,bank,end in [('ENTRY_BIN_TABLE_LOW:',packed[:12],'    ASSERT $ == $154C'),('ENTRY_BIN_TABLE_HIGH:',packed[12:],'ENTRY_RESUME_STATE_BALANCE:')]:
  lo=source.index(label)+len(label);hi=source.index(end,lo)
  source=source[:lo]+'\n    DB '+','.join(f'${v:02X}'for v in bank)+'\n'+source[hi:]
 p.write_text(source)
 (asm/'warnings/flags.asm').write_text('; Source-proven storage transforms, origins and bin-bias flags.\n'+''.join('    DB '+','.join(f'${flags(f):02X}'for f in doc['formations'][i:i+16])+'\n'for i in range(0,48,16))+'    ASSERT $ == $577E\n')

if __name__=='__main__':main()
