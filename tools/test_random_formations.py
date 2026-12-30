"""Execute group transforms, warnings, cleanup and unchanged native shadow copies."""
import argparse,itertools,json,os,subprocess
from pathlib import Path
from project import ROOT,config,current_build,sha,write
from test_three_warp_formations import lua
from entry_formations import direction_reversal, rotation_for_sample

def main():
 parser=argparse.ArgumentParser();parser.add_argument('--spacing-only',action='store_true');args=parser.parse_args()
 out,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
 catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text());formations=catalog['formations']
 # Reference pools by source planet, in order from Neptune to Earth.
 regular=[[0],[4],[8,9],[12,13],[16,18],[20,21]]
 chance=[list(range(i,i+4)) for i in range(24,48,4)]
 cases=[dict(kind=kind,side=s)for s in (0,1) for kind in ('copy','ring')]
 # Exercise every direct (no foreground time) release and both asteroid
 # angle sources using the same mapped-RAM return stub as normal launches.
 for f in formations:
  cases.append(dict(kind='init',immediate=True,stage=(f['id']%24//4)*4+(3 if f['chance'] else 0),
                    batch=f['batch']-1,side=0,bonus=f['chance'],records=formations[f['storage_id']]['records'],id=f['id']))
 cases.extend(dict(kind='asteroid',frame=frame) for frame in range(256))
 # Fractional bits select a variant first, then the family. Earth stays bonus.
 mixed = [[value for j in range(4) for value in (b[j],r[j*len(r)//4] if i<5 else b[j])]
          for i,(b,r) in enumerate(zip(chance,regular))]
 for bonus,pool in ((False,regular),(True,chance),(True,mixed)):
  # Cover each of the 6*5*4*3 ordered planet draws, plus repeated and
  # changing RNG samples to exercise both ends of the variant ranges.
  for ranks in itertools.product(*(range(n) for n in (6,5,4,3))):
   samples=[(rank*256+128)//n for rank,n in zip(ranks,(6,5,4,3))]
   cases.append(dict(kind='draw',bonus=bonus,mixed=pool is mixed,pool=pool,samples=samples))
  for sample in range(256):
   for samples in ([sample]*4,[sample,(sample*7)%256,255-sample,(sample*31)%256]):
    cases.append(dict(kind='draw',bonus=bonus,mixed=pool is mixed,pool=pool,samples=samples))

 for stage in range(24):
  bonus=stage%4==3
  for batch in range(4):
   f=formations[(24 if bonus else 0)+(stage//4)*4+batch]
   for side in (0,1):
    cases.append(dict(kind='init',stage=stage,batch=batch,side=side,bonus=bonus,
                      records=f['records'],inner=f['inner'],paired=f['paired'],cw=f['low_route_clockwise'],id=f['id'],glyph_code=f['glyph_code']))
 # Every type, all sixteen entrance bins and both random direction
 # samples. On2-warps direction must be independent of the sample; on1-warp
 # both directions must survive. Both cocktail sides are already covered above.
 for f in formations:
  for phase in ((3,)if f['chance']else(0,1,2)):
   for selector in (
                    (half+index for half in (0,128) for index in range(8)) if f['id']>=40 else
                    (rotation+direction for rotation in range(0,256,16)for direction in(0,1))):
    cases.append(dict(kind='init',stage=(f['id']%24//4)*4+phase,batch=f['batch']-1,
                      side=0,bonus=f['chance'],records=f['records'],inner=f['inner'],
                      paired=f['paired'],cw=f['low_route_clockwise'],id=f['id'],
                      glyph_code=f['glyph_code'],selector=selector))
 # Every possible first draw on each loop, including both sources per bonus shape.
 for loop in range(11):
  for phase in range(4):
   pool=chance if phase==3 else regular
   for choice in range(24):
    variants=pool[choice//4]
    selected_id=variants[(choice%4)*len(variants)//4]
    f=formations[selected_id]
    cases.append(dict(kind='init',stage=(loop*24+phase)%256,batch=choice%4,
      side=choice%2,bonus=phase==3,records=f['records'],inner=f['inner'],
      paired=f['paired'],cw=f['low_route_clockwise'],id=f['id'],glyph_code=f['glyph_code'],
      random_policy=True,type_selector=(choice*256+128)//24,selector=(choice*16+(choice%2))%256))
    if phase==1:
     cases.append(dict(cases[-1],selector=cases[-1]['selector']^1))
 # Exercise all 48 first-draw buckets on both sides. A ninth-ship
 # template grows a second five-member stream with its own base route.
 for choice in range(48):
  f=formations[mixed[choice//8][choice%8]]
  records=f['records']
  if len(records)==9:
   records=records[:5]+[records[5]]+[[a,r,t+records[1][2]-1] for a,r,t in records[5:]]
  for side in (0,1):
   cases.append(dict(kind='init',stage=51,batch=choice%4,side=side,bonus=True,
     records=records,inner=f['inner'],paired=f['paired'],cw=f['low_route_clockwise'],
     id=f['id'],glyph_code=f['glyph_code'],random_policy=True,mixed=True,
     type_selector=(choice*256+128)//48,selector=choice*4+side))
 for cancel,overwrite in ((True,False),(False,True)):
  for stage in (0,3,20,23):
   f=formations[(24 if stage%4==3 else 0)+(stage//4)*4]
   cases.append(dict(kind='init',stage=stage,batch=0,side=0,bonus=stage%4==3,records=f['records'],inner=f['inner'],paired=f['paired'],cw=f['low_route_clockwise'],id=f['id'],glyph_code=f['glyph_code'],cancel=cancel,overwrite=overwrite))
 # All256 fine angles/rotations, both directions, all wave reflections and cocktail sides.
 for value in range(256):
  for phase in range(4):
   for reverse in (0,128):
    cases.append(dict(kind='transform',stage=phase,side=value%2,angle=value,route=38|(value&128),rotation=(value*37)%256,reverse=reverse,secondary=False))
 for phase in range(4):
  cases.append(dict(kind='transform',stage=phase,side=1,angle=51,route=166,rotation=83,reverse=128,secondary=True))
 if args.spacing_only:
  cases=[]
  for code,percent in enumerate((100,125,150,200)):
   nibble=code|((3-code)<<2)
   data=[nibble|(nibble<<4)]*5+[nibble]
   for f in formations:
    chance=f['chance'];stage=f['id']%24//4*4+(3 if chance else 0)
    cases.append(dict(kind='init',stage=stage,batch=f['batch']-1,side=code%2,
      bonus=chance,records=f['records'],inner=f['inner'],paired=f['paired'],
      cw=f['low_route_clockwise'],id=f['id'],glyph_code=f['glyph_code'],spacingdata=data))
   for chance in (False,True):
    for secondary in (False,True):
     cases.append(dict(kind='transform',stage=3 if chance else 0,bonus=chance,side=1,
       angle=51,route=166,rotation=83,reverse=128,secondary=secondary,spacingdata=data))
 for c in cases:
  if c['kind']=='init' and c['stage']%4==1:
   c['expected_reverse']=128*direction_reversal(formations[c['id']],'counterclockwise',flip='x')
 from progression import CONFIG,encode_density
 spacing=list(encode_density(json.loads(CONFIG.read_text()))[124:130])
 run=out/('formation-spacing-test' if args.spacing_only else 'random-formations-test');run.mkdir(exist_ok=True)
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(cases=cases,bonus_starts=[[rotation_for_sample(i,r) for r in range(8)] for i in range(40,48)],spacing=spacing,spacing_only=args.spacing_only,offsets=[1 if f['direction_reference_clockwise'] else -1 for f in formations],arrow_codes=catalog["arrow_codes"],warning_frames=catalog["warning_frames"]))+'\n')
 (run/'result.json').unlink(missing_ok=True)
 script=ROOT/'tests/random-formations.lua';env=dict(os.environ,GYRUSS_RANDOM_FORMATIONS_CONFIG=str(fixture))
 result=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','1800','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=480)
 write(run/'mame.log',result.stdout+result.stderr)
 assert result.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 evidence=json.loads((run/'result.json').read_text())
 assert evidence['passed'],evidence
 assert evidence['checks']==len(cases) and (args.spacing_only or evidence['reversal_values']==2 and evidence['one_warp_types_all_bins_both_directions']==24),evidence
 assert sha(archive.read_bytes())==v['archive_sha256']
 write(out/('formation-spacing-test.json' if args.spacing_only else 'random-formations-test.json'),dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),scenario=evidence,limits='Declared source-built mapped-RAM fixtures, all24 stages/four batches/both cocktail sides, fine angular transforms, background ownership/expiry and native copy layout. Separate real-input gameplay and interrupt observations required.'))
 print(evidence,flush=True)
if __name__=='__main__':main()
