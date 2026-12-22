"""Source-built allocation proof: preserve title art and every unrelated chip byte."""
import json,re
from project import ROOT,current_build,sha,write

def main():
 canonical,cv=current_build('originals',True);out,v=current_build('gyruss-nova',True)
 doc=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())
 codes=doc['owned_codes']
 a=(canonical/'chips/gyrussk.4').read_bytes();b=(out/'chips/gyrussk.4').read_bytes()
 from title_logo import compile_logo,life_ship_glyphs
 hud=life_ship_glyphs()
 for code,glyph in hud.items():assert b[(code+256)*16:(code+257)*16]==bytes(glyph)
 _,new_logo=compile_logo()
 owned={i for code in set(codes)|set(new_logo)|set(hud) for i in range((code+256)*16,(code+257)*16)}
 assert all(x==y for i,(x,y)in enumerate(zip(a,b))if i not in owned)
 main=(canonical/'cpu-main.bin').read_bytes();logo=set(main[0x3398:0x345c])|{0x83}
 assert not logo.intersection(codes)
 assert set(new_logo)<=logo-{0x83}
 assert all(a[(c+256)*16:(c+257)*16]==b[(c+256)*16:(c+257)*16]for c in logo-set(new_logo)-set(hud))
 # Only the two sets of armor tint entries may differ in the sprite lookup PROM.
 armor=bytearray((canonical/'chips/gyrussk.pr1').read_bytes())
 armor[0xc2:0xc5]=bytes([3,3,7])
 armor[0xd2:0xd5]=bytes([4,3,3])
 assert (out/'chips/gyrussk.pr1').read_bytes()==armor
 # A black lookup is invisible on the playfield even for opaque pixels.
 # Test every parked pose against the complete shape in sprite ROM.
 from export_graphics import sprite
 raw=b''.join((out/'chips'/n).read_bytes() for n in ('gyrussk.6','gyrussk.5','gyrussk.8','gyrussk.7'))
 palette=(out/'chips/gyrussk.pr3').read_bytes()
 poses=(out/'cpu-main.bin').read_bytes()[0x3d31:0x3d49]
 for i in range(0,len(poses),3):
  code,_,attr=poses[i:i+3]
  pixels=sprite(raw,code&1,(code>>1)|((attr&32)<<2))
  pens={pen for row in pixels for pen in row if pen}
  # A nonzero navy tip still disappears against black at game scale.
  # Both armor states need full green on the tips and on the cyan/green
  # body. Pen 5 is the contrasting center detail (orange or gray).
  assert sum(row.count(3) for row in pixels)==2
  for bank in (13,12):
   for pen in (2,3):
    rgb=palette[armor[16*bank+pen]]
    assert rgb & 0x38 == 0x38, f'Dim parked outline, pose {i//3}, palette {bank}, pen {pen}'
  for bank in (13,12,4,5,6,7):
   assert all(palette[armor[16*bank+pen]] for pen in pens),f'Invisible parked pixel, pose {i//3}, palette {bank}'
 unchanged=[]
 from progressive_bonus import validate as validate_bonus_art
 validate_bonus_art({n:(out/'chips'/n).read_bytes()for n in ('gyrussk.6','gyrussk.5','gyrussk.8','gyrussk.7')})
 # The sub CPU now carries the compiled controls and bootstrap, so
 # check its production contracts including the canonical polar geometry.
 from capacity import validate
 features=json.loads((ROOT/'src/gyruss-nova/asm/manifest.json').read_text())['features']
 validate((out/'cpu-main.bin').read_bytes(),(out/'chips/gyrussk.9').read_bytes(),
          features['capacity_trial_v1'],features['adaptive_combat_stars_v1'])
 for name in ('gyrussk.5','gyrussk.7','gyrussk.pr2','gyrussk.pr3'):
  assert(canonical/'chips'/name).read_bytes()==(out/'chips'/name).read_bytes();unchanged.append(name)
 # This is a source-built reference audit, not a scan of supplied CPU ROMs.
 borrowers=[];preserved_borrowers=[];nova=(out/'cpu-main.bin').read_bytes()
 for line in(canonical/'ghidra-main.txt').read_text().splitlines():
  m=re.search(r'LD A,\(0x([0-9a-f]+)\)',line)
  if m:
   address=int(m[1],16)
   retired=[(0x253,0x4ab),(0x5399,0x5409),(0x570e,0x577e)]
   retired += [(f['source_address'],f['source_address']+1+3*len(f['records']))for f in doc['formations']if f['storage_id']!=f['id']]
   if any(a<=address<z for a,z in retired):
    if address in(0x154c,0x154f):
     pc={0x154c:0x4045,0x154f:0x5dce}[address]
     assert nova[address]==main[address]and nova[pc:pc+3]==main[pc:pc+3]
     preserved_borrowers.append(line)
    else:borrowers.append(line)
 assert not borrowers,borrowers
 assert main[0x4ab3:0x4abb]==(out/'cpu-main.bin').read_bytes()[0x4ab3:0x4abb]
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],canonical_source_sha256=cv['source_sha256'],allocated_warning_codes=codes,allocated_title_codes=sorted(new_logo),changed_tile_bytes=sum(x!=y for x,y in zip(a,b)),owned_tile_bytes=len(owned),preserved_title_codes=len(logo-set(new_logo)-set(hud)),other_chips_identical=unchanged,progressive_popup_views=[0x56,0x57,0x81,0x95],known_direct_borrowers=borrowers,preserved_borrowers=preserved_borrowers,limits='Checked warning, title, HUD, popup and six armor lookup entries. All unrelated graphics and borrowed154C/154F remain exact. Live tours/title/boot audit separately checks rendering and RAM use; diagnostics may intentionally display every graphic.')
 write(out/'formation-assets.json',report);print(report,flush=True)
if __name__=='__main__':main()
