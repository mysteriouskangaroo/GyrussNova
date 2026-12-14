"""Compare full source-built entry paths under arbitrary rotation and reversal."""
import json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write
from test_three_warp_formations import lua

def main():
 out,v=current_build('gyruss-nova',True);archive=Path(v['archive']);program=(out/'cpu-main.bin').read_bytes()
 catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
 cases=[]
 for f in catalog:
  # Select the actual first batch pointer from the shared current stage table.
  stage=(f['id']%24//4)*4+(3 if f['chance']else 0)
  row=(stage-1)%24;slot=0x5152+row*8+(f['batch']-1)*2
  p=int.from_bytes(program[slot:slot+2],'little')+1
  for rotation,reverse in ((0,0),*((a,r)for a in (1,31,64,95,127,160,223,255)for r in (0,128))):
   cases.append(dict(kind='route',p=p,record=f['records'][0],side=0,stage=stage,bonus=f['chance'],rotation=rotation,reverse=reverse,reflection=rotation,key=f"{f['id']}/{rotation}/{reverse}"))
 run=out/'random-formation-routes';run.mkdir(exist_ok=True)
 fixture=run/'config.lua';fixture.write_text('return '+lua(dict(nova=True,cases=cases))+'\n')
 script=ROOT/'tests/three-warp-formations.lua';env=dict(os.environ,GYRUSS_FORMATION_CONFIG=str(fixture))
 (run/'result.json').unlink(missing_ok=True)
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','500','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=env,capture_output=True,text=True,timeout=240)
 write(run/'mame.log',proc.stdout+proc.stderr)
 assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 result=json.loads((run/'result.json').read_text());assert result['passed'],result['errors']
 base={};samples=0
 for trace in result['traces']:
  key,rotation,reverse=map(int,trace['key'].split('/'))
  if rotation==0 and reverse==0:base[key]=trace['samples'];continue
  assert len(trace['samples'])==len(base[key]),trace['key']
  for old,new in zip(base[key],trace['samples']):
   assert old[:2]==new[:2]and old[4:]==new[4:],(trace['key'],old,new)
   assert new[2]==((-old[2]if reverse else old[2])+rotation*256)%65536,(trace['key'],old,new)
   assert new[3]==((128-old[3])%256 if reverse else old[3]),(trace['key'],old,new)
   samples+=1
 assert len(base)==48 and sha(archive.read_bytes())==v['archive_sha256']
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=sha(script.read_bytes()),fixture_sha256=sha(fixture.read_bytes()),complete_paths=len(result['traces']),matched_samples=samples,limits='Full physical-Z80 route interpreter/vector traces for all48 regular/chance batch leaders, eight fine/coarse rotations and both angular directions; identical radial travel, route clocks and state transitions. Fixtures are declared, not a substitute for real-input gameplay or physical-board timing.')
 write(out/'random-formation-routes.json',report);print(report,flush=True)
if __name__=='__main__':main()
