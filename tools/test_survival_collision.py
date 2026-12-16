"""Displayed-position player-shot hits, misses and actual parked-enemy awards."""
import argparse,json,os,subprocess
from pathlib import Path
from project import ROOT,current_build,config,sha,write

def main():
 p=argparse.ArgumentParser();p.add_argument('--baseline',action='store_true');a=p.parse_args()
 out=ROOT/'src/gyruss-nova/build'
 if a.baseline:
  held=out/'survival-validation/b41af3e964d8';v=json.loads((held/'verification.json').read_text());archive=held/'gyruss.7z'
 else:
  out,v=current_build('gyruss-nova',True);archive=Path(v['archive'])
 run=out/('survival-collision-baseline'if a.baseline else 'survival-collision');run.mkdir(exist_ok=True)
 script=ROOT/'tests/survival-collision.lua';digest=sha(script.read_bytes());archive_digest=sha(archive.read_bytes())
 (run/'result.json').unlink(missing_ok=True)
 proc=subprocess.run([config()['mame'],'gyruss','-noreadconfig','-rompath',str(archive.parent),'-window','-video','none','-sound','none','-nothrottle','-skip_gameinfo','-seconds_to_run','410','-autoboot_delay','0','-autoboot_script',str(script),'-cfg_directory',str(run/'cfg'),'-nvram_directory',str(run/'nvram')],cwd=run,env=os.environ,capture_output=True,text=True,timeout=240)
 write(run/'mame.log',proc.stdout+proc.stderr);assert proc.returncode==0 and(run/'result.json').exists(),str(run/'mame.log')
 r=json.loads((run/'result.json').read_text());report=dict(passed=r['passed'],source_sha256=v['source_sha256'],archive_sha256=archive_digest,script_sha256=digest,observations=r,limits='Declared one-target RAM/PC fixtures execute packaged590E collision dispatcher and05F7 BCD score commits; single/double shots, all36 slots, three rotations, hits/misses, native/survival modes. No subjective aiming or physical-board claim.')
 write(out/('survival-collision-baseline.json'if a.baseline else 'survival-collision.json'),report)
 print({k:v for k,v in r.items()if k!='errors'},'first errors:',r['errors'][:5],flush=True)
 assert sha(script.read_bytes())==digest and sha(archive.read_bytes())==archive_digest
 if a.baseline:assert not r['passed'],'Regression fixture did not reproduce old defect'
 else:assert r['passed']and r['hits']==432 and r['misses']==432 and r['commits']==432,str(run/'result.json')
if __name__=='__main__':main()
