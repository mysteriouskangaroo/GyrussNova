"""Observe actual native PRNG choices and initialized actors on later planets."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--delay',type=int,default=0);a=p.parse_args()
 out,v=current_build('gyruss-nova',True);run=out/('late-planet-entrances-'+str(a.delay));run.mkdir(exist_ok=True)
 script=ROOT/'tests/late-planet-entrances.lua';digest=sha(script.read_bytes());archive=Path(v['archive'])
 (run/'result.json').unlink(missing_ok=True)
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','840','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=dict(os.environ,GYRUSS_DEV_CONTROLS=str(ROOT/'tools/developer-controls.lua'),GYRUSS_START_DELAY=str(a.delay)),capture_output=True,text=True,timeout=240)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 r=json.loads((run/'result.json').read_text());assert r['completed']and len(r['records'])==36,r
 catalog=json.loads((ROOT/'src/gyruss-nova/asm/formation-catalog.json').read_text())['formations']
 for record in r['records']:
  stage=record['board']-1;f=catalog[(stage//4)*4+record['batch']-1]
  angle,route=f['records'][0][:2]
  if stage%4==1:angle=128-angle;route^=128
  elif stage%4==2:angle=-angle;route^=128
  if record['reverse']:angle=-angle;route^=128
  assert record['rotation']in f['entry_rotation_bins'],record
  assert record['angle']==(angle+record['rotation'])%256 and record['route']==route,record
 assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==v['archive_sha256']
 report=dict(passed=True,source_sha256=v['source_sha256'],archive_sha256=v['archive_sha256'],script_sha256=digest,observations=r,limits='Existing developer selector plus native directional/fire inputs and start timing; observer only reads actual first-actor initialization. No PRNG, entrance or ROM overrides; not an entropy-quality test.')
 write(out/('late-planet-entrances-'+str(a.delay)+'.json'),report)
 print('PASS36 actual entrance choices:',{board:[x['rotation']for x in r['records']if x['board']==board]for board in (13,14,15,17,18,19,21,22,23)},flush=True)
if __name__=='__main__':main()
