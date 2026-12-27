"""Observe actual native PRNG choices and initialized actors on later planets."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--delay',type=int,default=0);p.add_argument('--random-groups',action='store_true');a=p.parse_args()
 out,v=current_build('gyruss-nova',True);run=out/(('independent-group-gameplay-'if a.random_groups else'late-planet-entrances-')+str(a.delay));run.mkdir(exist_ok=True)
 script=ROOT/'tests/late-planet-entrances.lua';digest=sha(script.read_bytes());archive=Path(v['archive'])
 (run/'result.json').unlink(missing_ok=True)
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','840','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),GYRUSS_START_DELAY=str(a.delay),GYRUSS_RANDOM_GROUPS=str(int(a.random_groups))),capture_output=True,text=True,timeout=480)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 r=json.loads((run/'result.json').read_text());assert r['completed']and len(r['records'])==(28 if a.random_groups else 36) and r.get('resets',0)==0 and r.get('code_writes',0)==0,r
 catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
 seen=set()
 for record in r['records']:
  stage=record['board']-1;f=catalog[record['catalog']if a.random_groups else(stage//4)*4+record['batch']-1]
  if a.random_groups:
   key=(stage,record['attempt'],f['formation_type'])
   assert key not in seen,('repeated shape before death or stage change',key,record)
   seen.add(key)
   assert f['chance']==(stage%4==3),record
   assert record['count']==(10 if f['chance']else 6 if record['survival']else 9),record
   assert record['vector']==max((f['id']&252)-1,0),record
  angle,route=f['records'][0][:2]
  if stage%4==1:angle=128-angle;route^=128
  elif stage%4==2:angle=-angle;route^=128
  if record['reverse']:angle=-angle;route^=128
  assert record['rotation']in f['entry_rotation_bins'],record
  assert record['angle']==(angle+record['rotation'])%256 and record['route']==route,record
 assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==v['archive_sha256']
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=digest,observations=r,limits='Existing developer selector plus native directional/fire inputs and start timing; observer only reads actual first-actor initialization. No PRNG, entrance or ROM overrides; not an entropy-quality test.')
 write(out/(('independent-group-gameplay-'if a.random_groups else'late-planet-entrances-')+str(a.delay)+'.json'),report)
 print('PASS actual entrance choices:',dict(groups=len(r['records']),types=len({x['catalog']for x in r['records']}),rotations=len({x['rotation']for x in r['records']}),resets=r.get('resets'),code_writes=r.get('code_writes')),flush=True)
if __name__=='__main__':main()
